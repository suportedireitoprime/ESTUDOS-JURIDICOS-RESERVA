package br.com.app.gpu2675756.gpu0e7509bfb7bde52aef412888bb17a456

import android.os.StatFs
import com.google.android.play.agesignals.AgeSignalsAccessRequest
import com.google.android.play.agesignals.AgeSignalsManagerFactory
import com.google.android.play.agesignals.AgeSignalsRequest
import com.google.android.play.agesignals.model.AgeSignalsStatus
import com.google.android.play.agesignals.model.ApplicableAgeFeature
import com.google.android.play.agesignals.ApplicableAgeFeaturesRequest
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vacatio/offline_espaco")
            .setMethodCallHandler { call, result ->
                if (call.method == "espaco") {
                    val stat = StatFs(filesDir.path)
                    result.success(mapOf("total" to stat.totalBytes, "livre" to stat.availableBytes))
                } else result.notImplemented()
            }
        // Play Age Signals 0.0.6, fluxo oficial em 3 passos.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "estudos/age_signals")
            .setMethodCallHandler { call, result ->
                if (call.method != "consultar") { result.notImplemented(); return@setMethodCallHandler }
                val manager = AgeSignalsManagerFactory.create(applicationContext)
                manager.getApplicableAgeFeatures(ApplicableAgeFeaturesRequest.builder().build())
                    .addOnSuccessListener { features ->
                        val mandatory = features.features().contains(ApplicableAgeFeature.MANDATORY_SHARING)
                        val access = AgeSignalsAccessRequest.builder().setActivity(this).build()
                        manager.requestAgeSignalsAccess(access)
                            .addOnSuccessListener { accessResult ->
                                when (accessResult.ageSignalsStatus()) {
                                    AgeSignalsStatus.SHARED -> manager.checkAgeSignals(AgeSignalsRequest.builder().build())
                                        .addOnSuccessListener { signals ->
                                            result.success(mapOf(
                                                "status" to "SHARED",
                                                "ageLower" to signals.ageLower(),
                                                "ageUpper" to signals.ageUpper(),
                                                "mandatorySharing" to mandatory
                                            ))
                                        }
                                        .addOnFailureListener { result.success(mapOf("status" to "NOT_SHARED", "mandatorySharing" to mandatory)) }
                                    AgeSignalsStatus.VERIFICATION_REQUIRED ->
                                        result.success(mapOf("status" to "VERIFICATION_REQUIRED", "mandatorySharing" to mandatory))
                                    else -> result.success(mapOf("status" to "NOT_SHARED", "mandatorySharing" to mandatory))
                                }
                            }
                            .addOnFailureListener { result.success(mapOf("status" to "NOT_SHARED", "mandatorySharing" to mandatory)) }
                    }
                    .addOnFailureListener { result.success(mapOf("status" to "NOT_SHARED", "mandatorySharing" to false)) }
            }
    }
}
