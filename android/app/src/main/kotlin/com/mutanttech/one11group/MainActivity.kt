package com.mutanttech.one11group

import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterFragmentActivity(), EventChannel.StreamHandler {
    private val connectivity by lazy { getSystemService(ConnectivityManager::class.java) }
    private var callback: ConnectivityManager.NetworkCallback? = null
    private var channel: EventChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, "one11/image_prefetch")
        channel?.setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        // Older devices still load visible images normally.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            events.success(false)
            return
        }
        val listener = object : ConnectivityManager.NetworkCallback() {
            fun update() = runOnUiThread {
                if (callback !== this) return@runOnUiThread
                val caps = connectivity.getNetworkCapabilities(connectivity.activeNetwork)
                events.success(caps != null &&
                    caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) &&
                    caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) &&
                    !caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR))
            }

            override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) = update()
            override fun onLost(network: Network) = update()
        }
        connectivity.registerDefaultNetworkCallback(listener)
        callback = listener
        listener.update()
    }

    override fun onCancel(arguments: Any?) {
        callback?.let { connectivity.unregisterNetworkCallback(it) }
        callback = null
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        onCancel(null)
        channel?.setStreamHandler(null)
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
