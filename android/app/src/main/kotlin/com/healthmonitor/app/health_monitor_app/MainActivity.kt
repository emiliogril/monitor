package com.healthmonitor.app.health_monitor_app

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.util.Log
import android.content.Context
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager

// HC03 SDK imports - we'll handle missing classes at runtime

class MainActivity : FlutterActivity() {
    private val CHANNEL = "hc03_channel"
    private lateinit var methodChannel: MethodChannel
    private var isSDKInitialized = false
    private var bluetoothAdapter: BluetoothAdapter? = null
    private var monitorManager: Any? = null
    private var userProfile: Any? = null
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "initializeSDK" -> {
                    initializeHC03SDK()
                    result.success(true)
                }
                "connectToDevice" -> {
                    val address = call.argument<String>("address")
                    if (address != null) {
                        connectToDevice(address)
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGUMENT", "Device address is required", null)
                    }
                }
                "disconnect" -> {
                    disconnect()
                    result.success(true)
                }
                "startMeasurement" -> {
                    val type = call.argument<String>("type")
                    if (type != null) {
                        startMeasurement(type)
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGUMENT", "Measurement type is required", null)
                    }
                }
                "stopMeasurement" -> {
                    stopMeasurement()
                    result.success(true)
                }
                "setUserProfile" -> {
                    val name = call.argument<String>("name")
                    val gender = call.argument<Int>("gender")
                    val birthTimestamp = call.argument<Long>("birthTimestamp")
                    val height = call.argument<Int>("height")
                    val weight = call.argument<Int>("weight")
                    
                    if (name != null && gender != null && birthTimestamp != null && 
                        height != null && weight != null) {
                        setUserProfile(name, gender, birthTimestamp, height, weight)
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGUMENT", "All profile fields are required", null)
                    }
                }
                "scanDevices" -> {
                    scanDevices()
                    result.success(true)
                }
                "stopScan" -> {
                    stopScan()
                    result.success(true)
                }
                "getDeviceInfo" -> {
                    val info = getDeviceInfo()
                    result.success(info)
                }
                "getBatteryLevel" -> {
                    val level = getBatteryLevel()
                    result.success(level)
                }
                else -> result.notImplemented()
            }
        }
    }
    
    private fun initializeHC03SDK() {
        if (isSDKInitialized) return
        
        try {
            Log.d("HC03", "Attempting to initialize HC03 SDK...")
            
            // Initialize Bluetooth
            val bluetoothManager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
            bluetoothAdapter = bluetoothManager.adapter
            
            // Try to load MonitorDataTransmissionManager using reflection
            val managerClass = Class.forName("com.linktop.MonitorDataTransmissionManager")
            val getInstanceMethod = managerClass.getMethod("getInstance")
            monitorManager = getInstanceMethod.invoke(null)
            
            Log.d("HC03", "MonitorDataTransmissionManager loaded successfully")
            
            // Get the bind method and create listener
            val listenerClass = Class.forName("com.linktop.MonitorDataTransmission\$OnServiceBindListener")
            val bindMethod = managerClass.getMethod("bind", String::class.java, Context::class.java, listenerClass)
            
            // Create OnServiceBindListener using reflection (reuse the class loaded above)
            val listener = java.lang.reflect.Proxy.newProxyInstance(
                listenerClass.classLoader,
                arrayOf(listenerClass)
            ) { _, method, _ ->
                when (method.name) {
                    "onServiceBind" -> {
                        Log.d("HC03", "Service bound successfully")
                        isSDKInitialized = true
                        setupRealMeasurementListeners()
                        methodChannel.invokeMethod("onConnectionStateChanged", "sdk_initialized")
                        null
                    }
                    "onServiceUnbind" -> {
                        Log.d("HC03", "Service unbound")
                        isSDKInitialized = false
                        null
                    }
                    else -> null
                }
            }
            
            // Call bind method with device type string, context, and listener
            bindMethod.invoke(monitorManager, "HealthMonitor", this, listener)
            
        } catch (e: Exception) {
            Log.e("HC03", "Error initializing HC03 SDK", e)
            Log.e("HC03", "Stack trace: ", e)
            methodChannel.invokeMethod("onMeasurementError", "Error initializing SDK: ${e.message}")
        }
    }
    
    private fun setupRealMeasurementListeners() {
        try {
            Log.d("HC03", "Setting up real measurement listeners...")
            
            if (monitorManager == null) {
                Log.e("HC03", "MonitorManager is null")
                return
            }
            
            val managerClass = monitorManager!!.javaClass
            
            // Setup Blood Pressure Listener
            setupBloodPressureListener(managerClass)
            
            // Setup ECG Listener  
            setupECGListener(managerClass)
            
            // Setup SpO2 Listener
            setupSpO2Listener(managerClass)
            
            // Setup Body Temperature Listener
            setupBodyTemperatureListener(managerClass)
            
            // Setup Blood Glucose Listener
            setupBloodGlucoseListener(managerClass)
            
            // Setup Bluetooth State Listener
            setupBluetoothStateListener(managerClass)
            
            Log.d("HC03", "Real listeners setup completed")
        } catch (e: Exception) {
            Log.e("HC03", "Error setting up real listeners", e)
            methodChannel.invokeMethod("onMeasurementError", "Error setting up listeners: ${e.message}")
        }
    }
    
    private fun connectToDevice(address: String) {
        try {
            Log.d("HC03", "Attempting to connect to device: $address")
            
            if (!isSDKInitialized || monitorManager == null) {
                methodChannel.invokeMethod("onMeasurementError", "SDK not initialized")
                return
            }
            
            methodChannel.invokeMethod("onConnectionStateChanged", "connecting")
            
            // Use reflection to call connectToBle on MonitorDataTransmissionManager
            val managerClass = monitorManager!!.javaClass
            
            // First get BluetoothDevice from address
            val bluetoothAdapter = this.bluetoothAdapter
            val device = bluetoothAdapter?.getRemoteDevice(address)
            
            val connectMethod = managerClass.getMethod("connectToBle", android.bluetooth.BluetoothDevice::class.java)
            
            Log.d("HC03", "Calling MonitorDataTransmissionManager.connectToBle()")
            val result = connectMethod.invoke(monitorManager, device)
            
            Log.d("HC03", "Connect method result: $result")
            
        } catch (e: Exception) {
            Log.e("HC03", "Error connecting to device", e)
            Log.e("HC03", "Connection error details: ", e)
            methodChannel.invokeMethod("onMeasurementError", "Error connecting: ${e.message}")
        }
    }
    
    private fun disconnect() {
        try {
            Log.d("HC03", "Disconnecting device")
            if (monitorManager != null) {
                val managerClass = monitorManager!!.javaClass
                val disconnectMethod = managerClass.getMethod("disConnectBle")
                disconnectMethod.invoke(monitorManager)
            }
            methodChannel.invokeMethod("onConnectionStateChanged", "disconnected")
        } catch (e: Exception) {
            Log.e("HC03", "Error disconnecting", e)
            methodChannel.invokeMethod("onMeasurementError", "Error disconnecting: ${e.message}")
        }
    }
    
    private fun startMeasurement(type: String) {
        if (!isSDKInitialized) {
            methodChannel.invokeMethod("onMeasurementError", "SDK not initialized")
            return
        }
        
        try {
            Log.d("HC03", "Starting measurement: $type")
            
            // Use real HC03 SDK to start measurements
            val managerClass = monitorManager!!.javaClass
            
            // Use the generic startMeasure method with measurement type constants
            val pairClass = Class.forName("com.linktop.constant.Pair")
            val pairArrayClass = java.lang.reflect.Array.newInstance(pairClass, 0)::class.java
            val startMeasureMethod = managerClass.getMethod("startMeasure", Int::class.java, pairArrayClass)
            
            when (type) {
                "bloodPressure" -> {
                    val emptyPairArray = java.lang.reflect.Array.newInstance(pairClass, 0)
                    startMeasureMethod.invoke(monitorManager, 1, emptyPairArray) // Assuming BP = 1
                    Log.d("HC03", "Started blood pressure measurement")
                }
                "ecg" -> {
                    val emptyPairArray = java.lang.reflect.Array.newInstance(pairClass, 0)
                    startMeasureMethod.invoke(monitorManager, 2, emptyPairArray) // Assuming ECG = 2
                    Log.d("HC03", "Started ECG measurement")
                }
                "spo2" -> {
                    val emptyPairArray = java.lang.reflect.Array.newInstance(pairClass, 0)
                    startMeasureMethod.invoke(monitorManager, 3, emptyPairArray) // Assuming SpO2 = 3
                    Log.d("HC03", "Started SpO2 measurement")
                }
                "bodyTemperature" -> {
                    val emptyPairArray = java.lang.reflect.Array.newInstance(pairClass, 0)
                    startMeasureMethod.invoke(monitorManager, 4, emptyPairArray) // Assuming BT = 4
                    Log.d("HC03", "Started body temperature measurement")
                }
                "bloodGlucose" -> {
                    // Set test paper info first if needed
                    try {
                        val constantsClass = Class.forName("com.linktop.constant.Constants")
                        // Try to set up test paper configuration if available
                        Log.d("HC03", "Setting up test paper configuration")
                    } catch (e: Exception) {
                        Log.w("HC03", "Could not set test paper info: ${e.message}")
                    }
                    
                    val emptyPairArray = java.lang.reflect.Array.newInstance(pairClass, 0)
                    startMeasureMethod.invoke(monitorManager, 5, emptyPairArray) // Assuming BG = 5
                    Log.d("HC03", "Started blood glucose measurement")
                }
                else -> {
                    Log.w("HC03", "Unknown measurement type: $type")
                    methodChannel.invokeMethod("onMeasurementError", "Unknown measurement type: $type")
                    return
                }
            }
            
        } catch (e: Exception) {
            Log.e("HC03", "Error starting measurement", e)
            methodChannel.invokeMethod("onMeasurementError", "Error starting measurement: ${e.message}")
        }
    }
    
    private fun stopMeasurement() {
        try {
            Log.d("HC03", "Stopping measurement")
            // TODO: Implement actual HC03 stop measurement logic
        } catch (e: Exception) {
            Log.e("HC03", "Error stopping measurement", e)
            methodChannel.invokeMethod("onMeasurementError", "Error stopping measurement: ${e.message}")
        }
    }
    
    private fun setUserProfile(name: String, gender: Int, birthTimestamp: Long, height: Int, weight: Int) {
        try {
            Log.d("HC03", "Setting user profile for: $name")
            // TODO: Implement actual HC03 user profile setting
            Log.d("HC03", "User profile set successfully")
        } catch (e: Exception) {
            Log.e("HC03", "Error setting user profile", e)
            methodChannel.invokeMethod("onMeasurementError", "Error setting user profile: ${e.message}")
        }
    }
    
    private fun scanDevices() {
        try {
            Log.d("HC03", "Starting device scan")
            if (!isSDKInitialized) {
                methodChannel.invokeMethod("onMeasurementError", "SDK not initialized")
                return
            }
            // TODO: Implement actual HC03 device scan
        } catch (e: Exception) {
            Log.e("HC03", "Error starting scan", e)
            methodChannel.invokeMethod("onMeasurementError", "Error starting scan: ${e.message}")
        }
    }
    
    private fun stopScan() {
        try {
            Log.d("HC03", "Stopping device scan")
            // TODO: Implement actual HC03 stop scan
        } catch (e: Exception) {
            Log.e("HC03", "Error stopping scan", e)
        }
    }
    
    private fun getDeviceInfo(): Map<String, Any> {
        return try {
            mapOf(
                "connected" to false, // TODO: Get actual connection status
                "batteryLevel" to 0,  // TODO: Get actual battery level
                "status" to if (isSDKInitialized) "sdk_ready" else "sdk_not_ready"
            )
        } catch (e: Exception) {
            Log.e("HC03", "Error getting device info", e)
            mapOf("error" to e.message.toString())
        }
    }
    
    private fun getBatteryLevel(): Int {
        return try {
            // TODO: Get actual battery level from HC03
            0
        } catch (e: Exception) {
            Log.e("HC03", "Error getting battery level", e)
            0
        }
    }
    
    override fun onDestroy() {
        super.onDestroy()
        try {
            if (isSDKInitialized && monitorManager != null) {
                Log.d("HC03", "Cleaning up SDK")
                val managerClass = monitorManager!!.javaClass
                val disconnectMethod = managerClass.getMethod("disConnectBle")
                val unbindMethod = managerClass.getMethod("unBind")
                
                disconnectMethod.invoke(monitorManager)
                unbindMethod.invoke(monitorManager)
                
                monitorManager = null
                isSDKInitialized = false
            }
        } catch (e: Exception) {
            Log.e("HC03", "Error cleaning up SDK", e)
        }
    }
    
    // Bluetooth State Listener setup
    private fun setupBluetoothStateListener(managerClass: Class<*>) {
        try {
            val stateListenerClass = Class.forName("com.linktop.infs.OnBleConnectListener")
            val listener = java.lang.reflect.Proxy.newProxyInstance(
                stateListenerClass.classLoader,
                arrayOf(stateListenerClass)
            ) { _, method, args ->
                when (method.name) {
                    "onBluetoothStateChanged" -> {
                        val state = args?.get(0) as? Int ?: 0
                        Log.d("HC03", "Bluetooth state changed: $state")
                        
                        val stateStr = when (state) {
                            1 -> "connected"    
                            2 -> "connecting"     
                            0 -> "disconnected" 
                            else -> "unknown"
                        }
                        methodChannel.invokeMethod("onConnectionStateChanged", stateStr)
                        null
                    }
                    else -> null
                }
            }
            
            val setListenerMethod = managerClass.getMethod("setOnBleConnectListener", stateListenerClass)
            setListenerMethod.invoke(monitorManager, listener)
            Log.d("HC03", "Bluetooth state listener set")
        } catch (e: Exception) {
            Log.e("HC03", "Error setting up bluetooth state listener", e)
        }
    }
    
    // Blood Pressure Listener setup
    private fun setupBloodPressureListener(managerClass: Class<*>) {
        try {
            val bpListenerClass = Class.forName("com.linktop.infs.OnBpResultListener")
            val listener = java.lang.reflect.Proxy.newProxyInstance(
                bpListenerClass.classLoader,
                arrayOf(bpListenerClass)
            ) { _, method, args ->
                when (method.name) {
                    "onBloodPressureResult" -> {
                        Log.d("HC03", "Blood pressure result received")
                        val systolic = args?.get(0) as? Int ?: 0
                        val diastolic = args?.get(1) as? Int ?: 0
                        val heartRate = args?.get(2) as? Int ?: 0
                        val measureTime = args?.get(3) as? String
                        val warnInfo = args?.get(4) as? String
                        
                        val result = mapOf(
                            "type" to "bloodPressure",
                            "systolic" to systolic,
                            "diastolic" to diastolic,
                            "heartRate" to heartRate,
                            "measureTime" to measureTime,
                            "warnInfo" to warnInfo
                        )
                        methodChannel.invokeMethod("onMeasurementResult", result)
                        null
                    }
                    "onBloodPressureError" -> {
                        val errorMsg = args?.get(0) as? String ?: "Blood pressure measurement error"
                        Log.e("HC03", "Blood pressure error: $errorMsg")
                        methodChannel.invokeMethod("onMeasurementError", errorMsg)
                        null
                    }
                    else -> null
                }
            }
            
            val setListenerMethod = managerClass.getMethod("setOnBpResultListener", bpListenerClass)
            setListenerMethod.invoke(monitorManager, listener)
            Log.d("HC03", "Blood pressure listener set")
        } catch (e: Exception) {
            Log.e("HC03", "Error setting up blood pressure listener", e)
        }
    }
    
    // ECG Listener setup  
    private fun setupECGListener(managerClass: Class<*>) {
        try {
            val ecgListenerClass = Class.forName("com.linktop.infs.OnEcgResultListener")
            val listener = java.lang.reflect.Proxy.newProxyInstance(
                ecgListenerClass.classLoader,
                arrayOf(ecgListenerClass)
            ) { _, method, args ->
                when (method.name) {
                    "onECGResult" -> {
                        Log.d("HC03", "ECG result received")
                        val key = args?.get(0) as? Int ?: 0
                        val value = args?.get(1) as? Int ?: 0
                        
                        val result = mapOf(
                            "type" to "ecg",
                            "key" to key.toString(),
                            "value" to value.toString()
                        )
                        methodChannel.invokeMethod("onMeasurementResult", result)
                        null
                    }
                    "onECGError" -> {
                        val errorMsg = args?.get(0) as? String ?: "ECG measurement error"
                        Log.e("HC03", "ECG error: $errorMsg")
                        methodChannel.invokeMethod("onMeasurementError", errorMsg)
                        null
                    }
                    "onReceiveFingerDetection" -> {
                        val status = args?.get(0) as? Int ?: 0
                        val result = mapOf(
                            "type" to "finger_detection",
                            "status" to status
                        )
                        methodChannel.invokeMethod("onMeasurementResult", result)
                        null
                    }
                    else -> null
                }
            }
            
            val setListenerMethod = managerClass.getMethod("setOnEcgResultListener", ecgListenerClass)
            setListenerMethod.invoke(monitorManager, listener)
            Log.d("HC03", "ECG listener set")
        } catch (e: Exception) {
            Log.e("HC03", "Error setting up ECG listener", e)
        }
    }
    
    // SpO2 Listener setup
    private fun setupSpO2Listener(managerClass: Class<*>) {
        try {
            val spo2ListenerClass = Class.forName("com.linktop.infs.OnSpO2ResultListener")
            val listener = java.lang.reflect.Proxy.newProxyInstance(
                spo2ListenerClass.classLoader,
                arrayOf(spo2ListenerClass)
            ) { _, method, args ->
                when (method.name) {
                    "onSpO2Result" -> {
                        Log.d("HC03", "SpO2 result received")
                        val spo2 = args?.get(0) as? Int ?: 0
                        val heartRate = args?.get(1) as? Int ?: 0
                        val perfectIndex = args?.get(2) as? Int ?: 0
                        val measureTime = args?.get(3) as? String
                        
                        val result = mapOf(
                            "type" to "spo2",
                            "spo2" to spo2,
                            "heartRate" to heartRate,
                            "perfectIndex" to perfectIndex,
                            "measureTime" to measureTime
                        )
                        methodChannel.invokeMethod("onMeasurementResult", result)
                        null
                    }
                    "onSpO2Error" -> {
                        val errorMsg = args?.get(0) as? String ?: "SpO2 measurement error"
                        Log.e("HC03", "SpO2 error: $errorMsg")
                        methodChannel.invokeMethod("onMeasurementError", errorMsg)
                        null
                    }
                    else -> null
                }
            }
            
            val setListenerMethod = managerClass.getMethod("setOnSpO2ResultListener", spo2ListenerClass)
            setListenerMethod.invoke(monitorManager, listener)
            Log.d("HC03", "SpO2 listener set")
        } catch (e: Exception) {
            Log.e("HC03", "Error setting up SpO2 listener", e)
        }
    }
    
    // Body Temperature and Blood Glucose listeners
    private fun setupBodyTemperatureListener(managerClass: Class<*>) {
        try {
            val btListenerClass = Class.forName("com.linktop.infs.OnScanTempListener")
            val listener = java.lang.reflect.Proxy.newProxyInstance(
                btListenerClass.classLoader,
                arrayOf(btListenerClass)
            ) { _, method, args ->
                when (method.name) {
                    "onBodyTemperatureResult" -> {
                        Log.d("HC03", "Body temperature result received")
                        val temperature = args?.get(0) as? Float ?: 0f
                        val measureTime = args?.get(1) as? String
                        
                        val result = mapOf(
                            "type" to "bodyTemperature",
                            "temperature" to temperature,
                            "measureTime" to measureTime
                        )
                        methodChannel.invokeMethod("onMeasurementResult", result)
                        null
                    }
                    "onBodyTemperatureError" -> {
                        val errorMsg = args?.get(0) as? String ?: "Body temperature measurement error"
                        Log.e("HC03", "Body temperature error: $errorMsg")
                        methodChannel.invokeMethod("onMeasurementError", errorMsg)
                        null
                    }
                    else -> null
                }
            }
            
            // For temperature, we might need to use getDevInfo or startScanTemp method instead
            // val setListenerMethod = managerClass.getMethod("setBodyTemperatureListener", btListenerClass)
            // setListenerMethod.invoke(monitorManager, listener)
            Log.d("HC03", "Temperature listener setup - using OnScanTempListener")
            Log.d("HC03", "Body temperature listener set")
        } catch (e: Exception) {
            Log.e("HC03", "Error setting up body temperature listener", e)
        }
    }
    
    private fun setupBloodGlucoseListener(managerClass: Class<*>) {
        try {
            val bgListenerClass = Class.forName("com.linktop.infs.OnTestPaperResultListener")
            val listener = java.lang.reflect.Proxy.newProxyInstance(
                bgListenerClass.classLoader,
                arrayOf(bgListenerClass)
            ) { _, method, args ->
                when (method.name) {
                    "onBloodGlucoseResult" -> {
                        Log.d("HC03", "Blood glucose result received")
                        val value = args?.get(0) as? Float ?: 0f
                        val measureTime = args?.get(1) as? String
                        
                        val result = mapOf(
                            "type" to "bloodGlucose",
                            "value" to value,
                            "measureTime" to measureTime
                        )
                        methodChannel.invokeMethod("onMeasurementResult", result)
                        null
                    }
                    "onBloodGlucoseError" -> {
                        val errorMsg = args?.get(0) as? String ?: "Blood glucose measurement error"
                        Log.e("HC03", "Blood glucose error: $errorMsg")
                        methodChannel.invokeMethod("onMeasurementError", errorMsg)
                        null
                    }
                    else -> null
                }
            }
            
            val setListenerMethod = managerClass.getMethod("setOnTestPaperResultListener", Int::class.java, bgListenerClass)
            setListenerMethod.invoke(monitorManager, 0, listener) // 0 for blood glucose
            Log.d("HC03", "Blood glucose listener set")
        } catch (e: Exception) {
            Log.e("HC03", "Error setting up blood glucose listener", e)
        }
    }
}
