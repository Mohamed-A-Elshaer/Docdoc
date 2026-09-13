package com.example.docdoc

import android.app.Activity
import android.app.Application
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.autofill.AutofillManager
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private var stripeAutofillGuardRegistered = false
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Notifications.createNotificationChannels(this)
        disableAutofillOnDecorView()
        registerStripeAutofillGuard()
    }

    override fun onPause() {
        super.onPause()
        cancelPendingAutofill()
    }

    private fun disableAutofillOnDecorView() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        window.decorView.importantForAutofill =
            View.IMPORTANT_FOR_AUTOFILL_NO_EXCLUDE_DESCENDANTS
    }

    private fun cancelPendingAutofill() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        getSystemService(AutofillManager::class.java)?.cancel()
    }

    private fun registerStripeAutofillGuard() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        if (stripeAutofillGuardRegistered) return
        stripeAutofillGuardRegistered = true

        application.registerActivityLifecycleCallbacks(
            object : Application.ActivityLifecycleCallbacks {
                override fun onActivityCreated(
                    activity: Activity,
                    savedInstanceState: Bundle?,
                ) {
                    val className = activity.componentName.className.lowercase()
                    if (className.contains("stripe")) {
                        activity.window.decorView.importantForAutofill =
                            View.IMPORTANT_FOR_AUTOFILL_NO_EXCLUDE_DESCENDANTS
                    }
                }

                override fun onActivityStarted(activity: Activity) {}

                override fun onActivityResumed(activity: Activity) {}

                override fun onActivityPaused(activity: Activity) {
                    val className = activity.componentName.className.lowercase()
                    if (className.contains("stripe") &&
                        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                    ) {
                        activity.getSystemService(AutofillManager::class.java)?.cancel()
                    }
                }

                override fun onActivityStopped(activity: Activity) {}

                override fun onActivitySaveInstanceState(
                    activity: Activity,
                    outState: Bundle,
                ) {}

                override fun onActivityDestroyed(activity: Activity) {}
            },
        )
    }
}
