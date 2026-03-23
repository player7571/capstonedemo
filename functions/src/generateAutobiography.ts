import { HttpsError, onCall } from 'firebase-functions/v2/https';
import * as logger from 'firebase-functions/logger';
import OpenAI from 'openai';

import { autobiographySystemPrompt } from './prompts/autobiographyPrompt';

type LifeRecordInput = {
  id?: string;
  title?: string;
  content?: string;
  createdAt?: string;
};

type GenerateAutobiographyInput = {
  userId?: string;
  userName?: string;
  records?: LifeRecordInput[];
};

type AutobiographyDraft = {
  title: string;
  summary: string;
  content: string;
  tags: string[];
};

function getOpenAIClient(): OpenAI {
  const apiKey = process.env.OPENAI_API_KEY;
  if (!apiKey) {
    throw new HttpsError(
      'failed-precondition',
      'OPENAI_API_KEY가 설정되지 않았습니다.',
    );
  }

  return new OpenAI({ apiKey });
}

function buildInputText(data?: GenerateAutobiographyInput): string {
  const userName = data?.userName?.trim() || '사용자';
  const records = (data?.records ?? []).filter(
    (record) => (record.content ?? '').trim().length > 0,
  );

  if (records.length === 0) {
    throw new HttpsError(
      'failed-precondition',
      '기록이 없어 자서전을 생성할 수 없습니다.',
    );
  }

  const sections = records
    .map((record, index) => {
      const title = record.title?.trim() || `기록 ${index + 1}`;
      const content = record.content?.trim() || '';
      const createdAt = record.createdAt?.trim() || '날짜 미상';

      return [
        `[기록 ${index + 1}]`,
        `제목: ${title}`,
        `작성 시각: ${createdAt}`,
        `내용:`,
        content,
      ].join('\n');
    })
    .join('\n\n');

  return [
    `사용자 이름: ${userName}`,
    '',
    '아래는 사용자가 직접 말한 기록 원문입니다.',
    '반드시 이 내용만 근거로 자서전 초안을 구성하세요.',
    '',
    sections,
  ].join('\n');
}

function parseDraft(rawText: string): AutobiographyDraft {
  let parsed: unknown;

  try {
    parsed = JSON.parse(rawText);
  } catch (_) {
    throw new HttpsError('internal', '모델 응답을 JSON으로 해석하지 못했습니다.');
  }

  if (
    !parsed ||
    typeof parsed !== 'object' ||
    typeof (parsed as { title?: unknown }).title !== 'string' ||
    typeof (parsed as { summary?: unknown }).summary !== 'string' ||
    typeof (parsed as { content?: unknown }).content !== 'string' ||
    !Array.isArray((parsed as { tags?: unknown }).tags)
  ) {
    throw new HttpsError('internal', '모델 응답 구조가 올바르지 않습니다.');
  }

  const draft = parsed as {
    title: string;
    summary: string;
    content: string;
    tags: unknown[];
  };

  return {
    title: draft.title.trim(),
    summary: draft.summary.trim(),
    content: draft.content.trim(),
    tags: draft.tags
        .filter((tag): tag is string => typeof tag === 'string')
        .map((tag) => tag.trim())
        .filter((tag) => tag.length > 0)
        .slice(0, 6),
  };
}

export const generateAutobiography = onCall<GenerateAutobiographyInput>(
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError('unauthenticated', '로그인이 필요합니다.');
      }

      if (!process.env.OPENAI_API_KEY) {
        throw new HttpsError(
          'failed-precondition',
          'OPENAI_API_KEY가 설정되지 않았습니다.',
        );
      }

      const client = getOpenAIClient();

      const response = await client.responses.create({
        model: process.env.OPENAI_MODEL || 'gpt-5.4',
        input: [
          {
            role: 'system',
            content: autobiographySystemPrompt,
          },
          {
            role: 'user',
            content: buildInputText(request.data),
          },
        ],
        text: {
          format: {
            type: 'json_schema',
            name: 'autobiography_draft',
            strict: true,
            schema: {
              type: 'object',
              additionalProperties: false,
              properties: {
                title: {
                  type: 'string',
                  minLength: 1,
                },
                summary: {
                  type: 'string',
                  minLength: 1,
                },
                content: {
                  type: 'string',
                  minLength: 1,
                },
                tags: {
                  type: 'array',
                  minItems: 3,
                  maxItems: 6,
                  items: {
                    type: 'string',
                    minLength: 1,
                  },
                },
              },
              required: ['title', 'summary', 'content', 'tags'],
            },
          },
        },
      });

      if (!response.output_text?.trim()) {
        logger.error('OpenAI response missing output_text', {
          responseId: response.id,
          model: response.model,
        });
        throw new HttpsError('internal', '모델 응답 텍스트가 비어 있습니다.');
      }

      return parseDraft(response.output_text);
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      logger.error('generateAutobiography failed', {
        error: error instanceof Error ? error.message : String(error),
        stack: error instanceof Error ? error.stack : undefined,
      });

      throw new HttpsError(
        'internal',
        error instanceof Error ? error.message : '알 수 없는 내부 오류가 발생했습니다.',
      );
    }
  },
);
