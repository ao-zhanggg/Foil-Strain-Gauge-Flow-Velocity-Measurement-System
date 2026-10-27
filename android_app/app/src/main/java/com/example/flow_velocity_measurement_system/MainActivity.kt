package com.example.flow_velocity_measurement_system

import android.Manifest
import android.bluetooth.*
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.core.app.ActivityCompat
import androidx.core.content.FileProvider
import androidx.lifecycle.ViewModel
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.text.SimpleDateFormat
import java.util.*
import kotlin.math.abs
import kotlin.math.sqrt

// ==========================================
// 数据模型
// ==========================================
data class EmpiricalPoint(val v: String, val u: String)
data class HistoryData(val t: Float, val v: Float)
data class DeviceInfo(val name: String, val address: String, val rssi: Int)

// ==========================================
// ViewModel
// ==========================================
class MainViewModel : ViewModel() {
    var deviceConnected by mutableStateOf(false)
    var isMeasuring by mutableStateOf(false)
    var isScanning by mutableStateOf(false)
    var voltage by mutableStateOf("0.0000")
    var velocity by mutableStateOf("0.000")

    var paramU0 by mutableStateOf("0.0000")
    var paramK by mutableStateOf("1.000000e+0")
    var calibMode by mutableStateOf("theory")

    // 理论参数
    var paramL by mutableStateOf("100.0")
    var paramB by mutableStateOf("10.0")
    var paramH by mutableStateOf("1.0")
    var paramE by mutableStateOf("2e11")
    var paramRho by mutableStateOf("1000")
    var paramCd by mutableStateOf("1.1")
    var paramEb by mutableStateOf("5.0")
    var paramKStrain by mutableStateOf("2.0")
    var paramGain by mutableStateOf("1000.0")

    // 多点拟合
    val empiricalPoints = mutableStateListOf(
        EmpiricalPoint("", ""), EmpiricalPoint("", ""), EmpiricalPoint("", ""),
        EmpiricalPoint("", ""), EmpiricalPoint("", "")
    )

    val deviceList = mutableStateListOf<DeviceInfo>()
    val historyData = mutableStateListOf<HistoryData>()
    var measureStartTime: Long = 0

    fun calculateVelocity(vol: Float): String {
        val u0 = paramU0.toFloatOrNull() ?: 0f
        val k = paramK.toDoubleOrNull() ?: 1.0
        if (k == 0.0) return "0.000"
        val vSquare = (vol - u0) / k
        if (vSquare <= 0) return "0.000"
        return String.format(Locale.US, "%.3f", sqrt(vSquare))
    }

    fun calcTheoreticalK() {
        try {
            val l = paramL.toDouble() * 1e-3
            val b = paramB.toDouble() * 1e-3
            val h = paramH.toDouble() * 1e-3
            val e = paramE.toDouble()
            val rho = paramRho.toDouble()
            val cd = paramCd.toDouble()
            val eb = paramEb.toDouble()
            val kStrain = paramKStrain.toDouble()
            val g = paramGain.toDouble()

            val numerator = g * eb * kStrain * 3 * rho * cd * l * b
            val denominator = 2 * e * (h * h)
            if (denominator == 0.0) return

            val k = numerator / denominator
            paramK = String.format(Locale.US, "%.6e", k)
        } catch (e: Exception) {
            // Error handling
        }
    }

    fun calcEmpiricalFit() {
        val points = empiricalPoints.filter { it.v.isNotEmpty() && it.u.isNotEmpty() }
        if (points.size < 2) return

        val n = points.size
        var sumX = 0.0; var sumY = 0.0; var sumXY = 0.0; var sumX2 = 0.0
        for (p in points) {
            val v = p.v.toDoubleOrNull() ?: 0.0
            val u = p.u.toDoubleOrNull() ?: 0.0
            val x = v * v
            val y = u
            sumX += x; sumY += y; sumXY += x * y; sumX2 += x * x
        }

        val denominator = n * sumX2 - sumX * sumX
        if (abs(denominator) < 1e-12) return

        val k = (n * sumXY - sumX * sumY) / denominator
        val u0 = (sumY - k * sumX) / n

        paramK = String.format(Locale.US, "%.6e", k)
        paramU0 = String.format(Locale.US, "%.4f", u0)
    }
}

// ==========================================
// MainActivity
// ==========================================
class MainActivity : ComponentActivity() {
    private var bluetoothGatt: BluetoothGatt? = null
    private val targetServiceUuid = UUID.fromString("4fafc201-1fb5-459e-8fcc-c5c9c331914b")
    private val targetCharUuid = UUID.fromString("beb5483e-36e1-4688-b7f5-ea07361b26a8")

    private val requestPermissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { permissions ->
        val granted = permissions.entries.all { it.value }
        if (granted) {
            startScan()
        } else {
            Toast.makeText(uiContext(), R.string.msg_permission_required, Toast.LENGTH_SHORT).show()
        }
    }

    private lateinit var viewModel: MainViewModel
    private var appLanguage by mutableStateOf(LocaleHelper.LANGUAGE_CHINESE)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        appLanguage = LocaleHelper.getLanguage(this)
        setContent {
            viewModel = viewModel()
            AppLocalization(appLanguage) {
                AppTheme {
                    MainScreen(viewModel,
                        onScanClick = { checkPermissionsAndScan() },
                        onDisconnectClick = { disconnectDevice() },
                        onDeviceSelect = { connectToDevice(it) },
                        onExportClick = { exportData() },
                        onToggleLanguage = { appLanguage = LocaleHelper.toggleLanguage(this) }
                    )
                }
            }
        }
    }

    /** Context whose resources follow the in-app language choice, for use outside composition. */
    private fun uiContext(): Context = LocaleHelper.localizedContext(this, appLanguage)

    private fun checkPermissionsAndScan() {
        val permissions = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            permissions.add(Manifest.permission.BLUETOOTH_SCAN)
            permissions.add(Manifest.permission.BLUETOOTH_CONNECT)
        } else {
            permissions.add(Manifest.permission.ACCESS_FINE_LOCATION)
            permissions.add(Manifest.permission.ACCESS_COARSE_LOCATION)
        }

        if (permissions.all { ActivityCompat.checkSelfPermission(this, it) == PackageManager.PERMISSION_GRANTED }) {
            startScan()
        } else {
            requestPermissionLauncher.launch(permissions.toTypedArray())
        }
    }

    private fun startScan() {
        viewModel.isScanning = true
        viewModel.deviceList.clear()
        val bluetoothManager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
        val adapter = bluetoothManager.adapter
        
        if (ActivityCompat.checkSelfPermission(this, Manifest.permission.BLUETOOTH_SCAN) != PackageManager.PERMISSION_GRANTED && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) return

        adapter.bluetoothLeScanner?.startScan(scanCallback)

        // 15秒后停止扫描
        lifecycleScope.launch {
            delay(15000)
            stopScan()
        }
    }

    private val scanCallback = object : android.bluetooth.le.ScanCallback() {
        override fun onScanResult(callbackType: Int, result: android.bluetooth.le.ScanResult) {
            val device = result.device
            if (ActivityCompat.checkSelfPermission(this@MainActivity, Manifest.permission.BLUETOOTH_CONNECT) != PackageManager.PERMISSION_GRANTED && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) return
            val name = device.name
            if (name != null) {
                val existing = viewModel.deviceList.find { it.address == device.address }
                if (existing == null) {
                    viewModel.deviceList.add(DeviceInfo(name, device.address, result.rssi))
                }
            }
        }
    }

    private fun stopScan() {
        viewModel.isScanning = false
        val bluetoothManager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
        if (ActivityCompat.checkSelfPermission(this, Manifest.permission.BLUETOOTH_SCAN) == PackageManager.PERMISSION_GRANTED || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            bluetoothManager.adapter.bluetoothLeScanner?.stopScan(scanCallback)
        }
    }

    private fun connectToDevice(deviceInfo: DeviceInfo) {
        stopScan()
        val bluetoothManager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
        val device = bluetoothManager.adapter.getRemoteDevice(deviceInfo.address)
        
        if (ActivityCompat.checkSelfPermission(this, Manifest.permission.BLUETOOTH_CONNECT) != PackageManager.PERMISSION_GRANTED && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) return

        bluetoothGatt = device.connectGatt(this, false, gattCallback)
    }

    private val gattCallback = object : BluetoothGattCallback() {
        override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, newState: Int) {
            if (newState == BluetoothProfile.STATE_CONNECTED) {
                if (ActivityCompat.checkSelfPermission(this@MainActivity, Manifest.permission.BLUETOOTH_CONNECT) == PackageManager.PERMISSION_GRANTED || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
                    gatt.discoverServices()
                }
            } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                runOnUiThread {
                    viewModel.deviceConnected = false
                    viewModel.isMeasuring = false
                }
            }
        }

        override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
            if (status == BluetoothGatt.GATT_SUCCESS) {
                val service = gatt.getService(targetServiceUuid)
                val characteristic = service?.getCharacteristic(targetCharUuid)
                if (characteristic != null) {
                    if (ActivityCompat.checkSelfPermission(this@MainActivity, Manifest.permission.BLUETOOTH_CONNECT) == PackageManager.PERMISSION_GRANTED || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
                        gatt.setCharacteristicNotification(characteristic, true)
                        val descriptor = characteristic.getDescriptor(UUID.fromString("00002902-0000-1000-8000-00805f9b34fb"))
                        if (descriptor != null) {
                            descriptor.value = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
                            gatt.writeDescriptor(descriptor)
                        }
                        
                        runOnUiThread {
                            viewModel.deviceConnected = true
                            Toast.makeText(uiContext(), R.string.msg_device_connected, Toast.LENGTH_SHORT).show()
                        }
                    }
                }
            }
        }

        override fun onCharacteristicChanged(gatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic) {
            if (characteristic.uuid == targetCharUuid) {
                val data = characteristic.value
                if (data != null && data.size == 4) {
                    val rawFloat = ByteBuffer.wrap(data).order(ByteOrder.LITTLE_ENDIAN).float
                    runOnUiThread {
                        viewModel.voltage = String.format(Locale.US, "%.4f", rawFloat)
                        if (viewModel.isMeasuring) {
                            val velStr = viewModel.calculateVelocity(rawFloat)
                            viewModel.velocity = velStr
                            val t = (System.currentTimeMillis() - viewModel.measureStartTime) / 1000f
                            viewModel.historyData.add(HistoryData(t, velStr.toFloat()))
                            if (viewModel.historyData.size > 500) viewModel.historyData.removeAt(0)
                        }
                    }
                }
            }
        }
    }

    private fun disconnectDevice() {
        if (ActivityCompat.checkSelfPermission(this, Manifest.permission.BLUETOOTH_CONNECT) == PackageManager.PERMISSION_GRANTED || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            bluetoothGatt?.disconnect()
            bluetoothGatt?.close()
        }
        bluetoothGatt = null
        viewModel.deviceConnected = false
        viewModel.isMeasuring = false
    }

    private fun exportData() {
        if (viewModel.historyData.isEmpty()) return
        val context = uiContext()
        val csv = StringBuilder("\ufeff")
            .append(context.getString(R.string.csv_col_time)).append(',')
            .append(context.getString(R.string.csv_col_velocity)).append('\n')
        viewModel.historyData.forEach {
            csv.append(String.format(Locale.US, "%.3f", it.t)).append(",").append(it.v).append("\n")
        }
        
        val timeStr = SimpleDateFormat(context.getString(R.string.export_time_pattern), Locale.US).format(Date())
        val fileName = context.getString(R.string.export_file_name, timeStr)
        
        try {
            val file = java.io.File(getExternalFilesDir(null), fileName)
            file.writeText(csv.toString())
            Toast.makeText(context, context.getString(R.string.msg_exported_to, file.absolutePath), Toast.LENGTH_LONG).show()
            
            // Share intent
            val uri = FileProvider.getUriForFile(this, "${packageName}.fileprovider", file)
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "text/comma-separated-values"
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(intent, context.getString(R.string.share_csv_title)))
        } catch (e: Exception) {
            Toast.makeText(context, R.string.msg_export_failed, Toast.LENGTH_SHORT).show()
        }
    }
}

// ==========================================
// UI 组件
// ==========================================

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun MainScreen(
    viewModel: MainViewModel,
    onScanClick: () -> Unit,
    onDisconnectClick: () -> Unit,
    onDeviceSelect: (DeviceInfo) -> Unit,
    onExportClick: () -> Unit,
    onToggleLanguage: () -> Unit
) {
    val scrollState = rememberScrollState()
    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(Color(0xFFF3F4F6))
            .verticalScroll(scrollState)
            .padding(16.dp)
    ) {
        // Language switch bar
        Row(
            modifier = Modifier.fillMaxWidth().padding(bottom = 12.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                stringResource(R.string.screen_title),
                modifier = Modifier.weight(1f),
                fontSize = 18.sp,
                fontWeight = FontWeight.Bold
            )
            OutlinedButton(onClick = onToggleLanguage) {
                Text(stringResource(R.string.switch_language))
            }
        }

        // 1. 连接卡片
        Card(modifier = Modifier.fillMaxWidth().padding(bottom = 12.dp)) {
            Row(
                modifier = Modifier.padding(16.dp).fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(modifier = Modifier.size(10.dp).background(if (viewModel.deviceConnected) Color.Green else Color.Gray, shape = CircleShape))
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(stringResource(if (viewModel.deviceConnected) R.string.device_connected else R.string.device_not_connected))
                }
                Button(
                    onClick = { if (viewModel.deviceConnected) onDisconnectClick() else onScanClick() },
                    colors = ButtonDefaults.buttonColors(containerColor = if (viewModel.deviceConnected) Color.Red else Color.Blue)
                ) {
                    Text(stringResource(if (viewModel.deviceConnected) R.string.action_disconnect else R.string.action_scan_devices))
                }
            }
        }

        // 2. 监测卡片
        Card(modifier = Modifier.fillMaxWidth().padding(bottom = 12.dp)) {
            Column(modifier = Modifier.padding(16.dp)) {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceAround) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(stringResource(R.string.label_filtered_voltage), fontSize = 12.sp, color = Color.Gray)
                        Text(viewModel.voltage, fontSize = 24.sp, fontWeight = FontWeight.Bold, color = Color.Blue)
                    }
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(stringResource(R.string.label_flow_velocity), fontSize = 12.sp, color = Color.Gray)
                        Text(if (viewModel.isMeasuring) viewModel.velocity else "--", fontSize = 24.sp, fontWeight = FontWeight.Bold, color = if (viewModel.isMeasuring) Color(0xFF10B981) else Color.Gray)
                    }
                }
                Spacer(modifier = Modifier.height(16.dp))
                Button(
                    onClick = {
                        if (!viewModel.isMeasuring) {
                            viewModel.measureStartTime = System.currentTimeMillis()
                            viewModel.historyData.clear()
                        }
                        viewModel.isMeasuring = !viewModel.isMeasuring
                    },
                    modifier = Modifier.fillMaxWidth(),
                    enabled = viewModel.deviceConnected,
                    colors = ButtonDefaults.buttonColors(containerColor = if (viewModel.isMeasuring) Color.Red else Color(0xFF10B981))
                ) {
                    Text(stringResource(if (viewModel.isMeasuring) R.string.action_stop_measurement else R.string.action_start_measurement))
                }
            }
        }

        // 3. 图表卡片
        Card(modifier = Modifier.fillMaxWidth().padding(bottom = 12.dp)) {
            Column(modifier = Modifier.padding(16.dp)) {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Text(stringResource(R.string.label_velocity_curve), modifier = Modifier.weight(1f), fontWeight = FontWeight.Bold)
                    Text(stringResource(R.string.label_sliding_window), fontSize = 12.sp, color = Color.Gray)
                }
                Spacer(modifier = Modifier.height(8.dp))
                VelocityChart(viewModel.historyData)
            }
        }

        // 4. 定标卡片
        Card(modifier = Modifier.fillMaxWidth().padding(bottom = 12.dp)) {
            Column(modifier = Modifier.padding(16.dp)) {
                Text(stringResource(R.string.label_calibration_title), fontWeight = FontWeight.Bold)
                
                Spacer(modifier = Modifier.height(12.dp))
                Text(stringResource(R.string.label_zero_point_step), fontSize = 14.sp)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                    Text(stringResource(R.string.label_current_u0, viewModel.paramU0), modifier = Modifier.weight(1f), color = Color.Blue)
                    Button(onClick = { viewModel.paramU0 = viewModel.voltage }) {
                        Text(stringResource(R.string.action_extract_voltage))
                    }
                }

                Spacer(modifier = Modifier.height(12.dp))
                Text(stringResource(R.string.label_k_step), fontSize = 14.sp)
                // FlowRow keeps the two options side by side when they fit
                // (Chinese) and wraps them onto separate lines when the labels
                // are long (English), instead of squeezing one to zero width.
                FlowRow(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(16.dp),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        RadioButton(selected = viewModel.calibMode == "theory", onClick = { viewModel.calibMode = "theory" })
                        Text(stringResource(R.string.radio_theoretical))
                    }
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        RadioButton(selected = viewModel.calibMode == "empirical", onClick = { viewModel.calibMode = "empirical" })
                        Text(stringResource(R.string.radio_empirical))
                    }
                }

                if (viewModel.calibMode == "theory") {
                    TheoreticalInputs(viewModel)
                    Button(onClick = { viewModel.calcTheoreticalK() }, modifier = Modifier.fillMaxWidth()) {
                        Text(stringResource(R.string.action_generate_k))
                    }
                } else {
                    EmpiricalInputs(viewModel)
                    Button(onClick = { viewModel.calcEmpiricalFit() }, modifier = Modifier.fillMaxWidth()) {
                        Text(stringResource(R.string.action_fit_k))
                    }
                }
                
                Spacer(modifier = Modifier.height(8.dp))
                Text(stringResource(R.string.label_active_k, viewModel.paramK), fontSize = 12.sp)
            }
        }

        // 5. 导出
        Button(onClick = onExportClick, modifier = Modifier.fillMaxWidth(), colors = ButtonDefaults.buttonColors(containerColor = Color.Gray)) {
            Text(stringResource(R.string.action_export_csv))
        }
    }

    if (viewModel.isScanning) {
        DeviceSelectionDialog(viewModel.deviceList, onDeviceSelect, onDismiss = { viewModel.isScanning = false })
    }
}

@Composable
fun VelocityChart(data: List<HistoryData>) {
    Canvas(modifier = Modifier.fillMaxWidth().height(200.dp).background(Color.White)) {
        val width = size.width
        val height = size.height
        
        // 坐标轴
        drawLine(Color.LightGray, Offset(0f, height), Offset(width, height), strokeWidth = 2f)
        
        if (data.size < 2) return@Canvas

        val currentTime = data.last().t
        val windowTime = 15f
        val minTime = maxOf(0f, currentTime - windowTime)
        val maxV = maxOf(data.map { it.v }.maxOrNull() ?: 2f, 2f) * 1.2f

        val path = Path()
        var started = false
        data.forEach { point ->
            if (point.t >= minTime) {
                val x = ((point.t - minTime) / windowTime) * width
                val y = height - (point.v / maxV) * height
                if (!started) {
                    path.moveTo(x, y)
                    started = true
                } else {
                    path.lineTo(x, y)
                }
            }
        }
        drawPath(path, Color(0xFF10B981), style = Stroke(width = 4f))
    }
}

@Composable
fun TheoreticalInputs(viewModel: MainViewModel) {
    Column {
        Row {
            Box(Modifier.weight(1f)) { InputField(stringResource(R.string.param_beam_length), viewModel.paramL) { viewModel.paramL = it } }
            Box(Modifier.weight(1f)) { InputField(stringResource(R.string.param_beam_width), viewModel.paramB) { viewModel.paramB = it } }
        }
        Row {
            Box(Modifier.weight(1f)) { InputField(stringResource(R.string.param_beam_thickness), viewModel.paramH) { viewModel.paramH = it } }
            Box(Modifier.weight(1f)) { InputField(stringResource(R.string.param_youngs_modulus), viewModel.paramE) { viewModel.paramE = it } }
        }
        Row {
            Box(Modifier.weight(1f)) { InputField(stringResource(R.string.param_density), viewModel.paramRho) { viewModel.paramRho = it } }
            Box(Modifier.weight(1f)) { InputField(stringResource(R.string.param_drag_coefficient), viewModel.paramCd) { viewModel.paramCd = it } }
        }
        Row {
            Box(Modifier.weight(1f)) { InputField(stringResource(R.string.param_bridge_excitation), viewModel.paramEb) { viewModel.paramEb = it } }
            Box(Modifier.weight(1f)) { InputField(stringResource(R.string.param_gauge_factor), viewModel.paramKStrain) { viewModel.paramKStrain = it } }
        }
        InputField(stringResource(R.string.param_amplifier_gain), viewModel.paramGain) { viewModel.paramGain = it }
    }
}

@Composable
fun InputField(label: String, value: String, onValueChange: (String) -> Unit) {
    Column(modifier = Modifier.fillMaxWidth().padding(4.dp)) {
        Text(label, fontSize = 10.sp)
        OutlinedTextField(
            value = value,
            onValueChange = onValueChange,
            modifier = Modifier.fillMaxWidth(),
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
            singleLine = true
        )
    }
}

@Composable
fun EmpiricalInputs(viewModel: MainViewModel) {
    Column {
        Row(modifier = Modifier.fillMaxWidth()) {
            Text(stringResource(R.string.label_reference_velocity), modifier = Modifier.weight(1f))
            Text(stringResource(R.string.label_measured_voltage), modifier = Modifier.weight(1f))
        }
        viewModel.empiricalPoints.forEachIndexed { index, point ->
            Row(modifier = Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text("${index + 1}", modifier = Modifier.width(20.dp))
                OutlinedTextField(
                    value = point.v,
                    onValueChange = { viewModel.empiricalPoints[index] = point.copy(v = it) },
                    modifier = Modifier.weight(1f).padding(4.dp),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number)
                )
                OutlinedTextField(
                    value = point.u,
                    onValueChange = { viewModel.empiricalPoints[index] = point.copy(u = it) },
                    modifier = Modifier.weight(1f).padding(4.dp),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number)
                )
            }
        }
    }
}

@Composable
fun DeviceSelectionDialog(deviceList: List<DeviceInfo>, onDeviceSelect: (DeviceInfo) -> Unit, onDismiss: () -> Unit) {
    Dialog(onDismissRequest = onDismiss) {
        Card {
            Column(modifier = Modifier.padding(16.dp).fillMaxWidth()) {
                Text(stringResource(R.string.dialog_select_device), fontWeight = FontWeight.Bold, fontSize = 18.sp)
                Spacer(modifier = Modifier.height(16.dp))
                LazyColumn(modifier = Modifier.heightIn(max = 400.dp)) {
                    items(deviceList) { device ->
                        Row(
                            modifier = Modifier.fillMaxWidth().clickable { onDeviceSelect(device) }.padding(8.dp),
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Column {
                                Text(device.name, fontWeight = FontWeight.Bold)
                                Text(device.address, fontSize = 12.sp, color = Color.Gray)
                            }
                            Text("${device.rssi} dBm", color = if (device.rssi > -60) Color(0xFF10B981) else Color.Gray)
                        }
                    }
                }
                if (deviceList.isEmpty()) {
                    Text(stringResource(R.string.msg_searching_devices), modifier = Modifier.padding(16.dp))
                }
                Button(onClick = onDismiss, modifier = Modifier.align(Alignment.End)) {
                    Text(stringResource(R.string.action_cancel))
                }
            }
        }
    }
}

/**
 * Makes every `stringResource` call inside [content] resolve against [language],
 * so the one-tap toggle switches the whole interface without recreating the
 * Activity and therefore without interrupting an ongoing BLE measurement.
 */
@Composable
fun AppLocalization(language: String, content: @Composable () -> Unit) {
    val baseContext = LocalContext.current
    val localizedContext = remember(language, baseContext) {
        LocaleHelper.localizedContext(baseContext, language)
    }
    CompositionLocalProvider(LocalContext provides localizedContext, content = content)
}

@Composable
fun AppTheme(content: @Composable () -> Unit) {
    MaterialTheme(content = content)
}

@androidx.compose.ui.tooling.preview.Preview(showBackground = true)
@Composable
fun MainScreenPreview() {
    val viewModel = MainViewModel()
    AppTheme {
        MainScreen(viewModel, {}, {}, {}, {}, {})
    }
}
