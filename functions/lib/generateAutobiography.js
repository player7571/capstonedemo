"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.generateAutobiography = void 0;
const https_1 = require("firebase-functions/v2/https");
const logger = __importStar(require("firebase-functions/logger"));
const openai_1 = __importDefault(require("openai"));
const autobiographyPrompt_1 = require("./prompts/autobiographyPrompt");
function getOpenAIClient() {
    const apiKey = process.env.OPENAI_API_KEY;
    if (!apiKey) {
        throw new https_1.HttpsError('failed-precondition', 'OPENAI_API_KEY가 설정되지 않았습니다.');
    }
    return new openai_1.default({ apiKey });
}
function buildInputText(data) {
    const userName = data?.userName?.trim() || '사용자';
    const records = (data?.records ?? []).filter((record) => (record.content ?? '').trim().length > 0);
    if (records.length === 0) {
        throw new https_1.HttpsError('failed-precondition', '기록이 없어 자서전을 생성할 수 없습니다.');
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
function parseDraft(rawText) {
    let parsed;
    try {
        parsed = JSON.parse(rawText);
    }
    catch (_) {
        throw new https_1.HttpsError('internal', '모델 응답을 JSON으로 해석하지 못했습니다.');
    }
    if (!parsed ||
        typeof parsed !== 'object' ||
        typeof parsed.title !== 'string' ||
        typeof parsed.summary !== 'string' ||
        typeof parsed.content !== 'string' ||
        !Array.isArray(parsed.tags)) {
        throw new https_1.HttpsError('internal', '모델 응답 구조가 올바르지 않습니다.');
    }
    const draft = parsed;
    return {
        title: draft.title.trim(),
        summary: draft.summary.trim(),
        content: draft.content.trim(),
        tags: draft.tags
            .filter((tag) => typeof tag === 'string')
            .map((tag) => tag.trim())
            .filter((tag) => tag.length > 0)
            .slice(0, 6),
    };
}
exports.generateAutobiography = (0, https_1.onCall)(async (request) => {
    try {
        if (!request.auth) {
            throw new https_1.HttpsError('unauthenticated', '로그인이 필요합니다.');
        }
        if (!process.env.OPENAI_API_KEY) {
            throw new https_1.HttpsError('failed-precondition', 'OPENAI_API_KEY가 설정되지 않았습니다.');
        }
        const client = getOpenAIClient();
        const response = await client.responses.create({
            model: process.env.OPENAI_MODEL || 'gpt-5.4',
            input: [
                {
                    role: 'system',
                    content: autobiographyPrompt_1.autobiographySystemPrompt,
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
            throw new https_1.HttpsError('internal', '모델 응답 텍스트가 비어 있습니다.');
        }
        return parseDraft(response.output_text);
    }
    catch (error) {
        if (error instanceof https_1.HttpsError) {
            throw error;
        }
        logger.error('generateAutobiography failed', {
            error: error instanceof Error ? error.message : String(error),
            stack: error instanceof Error ? error.stack : undefined,
        });
        throw new https_1.HttpsError('internal', error instanceof Error ? error.message : '알 수 없는 내부 오류가 발생했습니다.');
    }
});
