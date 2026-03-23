package com.example.capstonedemo

import android.os.Bundle
import android.speech.tts.TextToSpeech
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    private val channelName = "capstonedemo/text_to_speech"
    private var textToSpeech: TextToSpeech? = null
    private var isTtsReady = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ensureTextToSpeech()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "initialize" -> {
                        ensureTextToSpeech()
                        result.success(null)
                    }

                    "speak" -> handleSpeak(call, result)
                    "stop" -> {
                        textToSpeech?.stop()
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onInit(status: Int) {
        isTtsReady = status == TextToSpeech.SUCCESS
        if (isTtsReady) {
            textToSpeech?.language = Locale.KOREA
        }
    }

    override fun onDestroy() {
        textToSpeech?.stop()
        textToSpeech?.shutdown()
        textToSpeech = null
        super.onDestroy()
    }

    private fun ensureTextToSpeech() {
        if (textToSpeech == null) {
            textToSpeech = TextToSpeech(this, this)
        }
    }

    private fun handleSpeak(call: MethodCall, result: MethodChannel.Result) {
        ensureTextToSpeech()
        val tts = textToSpeech
        if (tts == null || !isTtsReady) {
            result.error("tts_unavailable", "기기 음성 엔진을 초기화하지 못했습니다.", null)
            return
        }

        val text = call.argument<String>("text")?.trim().orEmpty()
        if (text.isEmpty()) {
            result.success(null)
            return
        }

        val languageTag = call.argument<String>("language") ?: "ko-KR"
        val speechRate = (call.argument<Double>("speechRate") ?: 0.42).toFloat()
        val pitch = (call.argument<Double>("pitch") ?: 1.0).toFloat()

        val locale = Locale.forLanguageTag(languageTag)
        val languageResult = tts.setLanguage(locale)
        if (languageResult == TextToSpeech.LANG_MISSING_DATA ||
            languageResult == TextToSpeech.LANG_NOT_SUPPORTED
        ) {
            result.error("tts_language_error", "한국어 음성 엔진을 사용할 수 없습니다.", null)
            return
        }

        tts.setSpeechRate(speechRate)
        tts.setPitch(pitch)
        tts.stop()
        tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, "capstonedemo-tts")
        result.success(null)
    }
}
