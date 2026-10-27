/**
 * Bilingual interface text for the HarmonyOS build.
 *
 * English wording follows the English paper (APS format) so that the Android
 * app, the WeChat Mini Program and this build all use the same terminology
 * (gauge factor Ks, reference velocity, sliding window, ...).
 *
 * The module holds plain data and pure functions only; the current language
 * lives in AppStorage under `appLanguage` (see Index.ets), so switching it
 * re-renders every Text that reads this table.
 */

export const LANG_ZH: string = 'zh';
export const LANG_EN: string = 'en';
export const LANGUAGE_KEY: string = 'appLanguage';

export interface Texts {
  // Top bar
  screenTitle: string;
  switchLanguage: string;

  // Connection
  deviceConnected: string;
  deviceNotConnected: string;
  deviceConnecting: string;
  actionDisconnect: string;
  actionScanDevices: string;

  // Real-time monitoring
  labelFilteredVoltage: string;
  labelFlowVelocity: string;
  actionStopMeasurement: string;
  actionStartMeasurement: string;

  // Chart
  labelVelocityCurve: string;
  labelSlidingWindow: string;

  // System calibration
  labelCalibrationTitle: string;
  labelZeroPointStep: string;
  labelCurrentU0Prefix: string;
  actionExtractVoltage: string;
  labelKStep: string;
  radioTheoretical: string;
  radioEmpirical: string;
  actionGenerateK: string;
  actionFitK: string;
  labelActiveKPrefix: string;

  // Theoretical parameters
  paramBeamLength: string;
  paramBeamWidth: string;
  paramBeamThickness: string;
  paramYoungsModulus: string;
  paramDensity: string;
  paramDragCoefficient: string;
  paramBridgeExcitation: string;
  paramGaugeFactor: string;
  paramAmplifierGain: string;

  // Short parameter names used in validation prompts
  pnameBeamLength: string;
  pnameBeamWidth: string;
  pnameBeamThickness: string;
  pnameYoungsModulus: string;
  pnameDensity: string;
  pnameDragCoefficient: string;
  pnameBridgeExcitation: string;
  pnameGaugeFactor: string;
  pnameAmplifierGain: string;

  // Multipoint fitting
  labelReferenceVelocity: string;
  labelMeasuredVoltage: string;
  placeholderVelocity: string;
  placeholderVoltage: string;

  // Device selection
  dialogSelectDevice: string;
  actionCancel: string;
  msgSearchingDevices: string;

  // Data export
  actionExportCsv: string;
  csvColTime: string;
  csvColVelocity: string;
  exportFileName: string;
  msgNoData: string;
  msgExporting: string;
  msgCsvGenerateFailedDetail: string;
  msgExportSuccessTitle: string;
  msgExportSuccessContent: string;
  actionCopyData: string;
  msgCopied: string;
  msgCopyFailed: string;

  // Prompts
  msgInvalidVoltage: string;
  msgU0Calibrated: string;
  msgParamInvalid: string;
  msgParamMustBePositive: string;
  msgParamError: string;
  msgTheoreticalKDone: string;
  msgNeedTwoPoints: string;
  msgInvalidEmpiricalData: string;
  msgFitDataAbnormal: string;
  msgPhysicsWarningTitle: string;
  msgPhysicsWarningContent: string;
  msgFitSuccessTitle: string;
  msgFitSuccessContent: string;
  msgConfirm: string;
  msgStartRecording: string;
  msgNoDeviceRetry: string;
  msgScanStartFailedDetail: string;
  msgEnablingBluetooth: string;
  msgConnectingTo: string;
  msgConnectFailedDetail: string;
  msgDisconnected: string;
  msgDeviceDisconnected: string;
  msgServiceNotFound: string;
  msgCharacteristicNotFound: string;
  msgHandshakeOk: string;
  msgEnableNotifyFailedDetail: string;
  msgGetServicesFailedDetail: string;
}

const ZH: Texts = {
  screenTitle: '流速测量系统',
  switchLanguage: 'English',

  deviceConnected: '已连接',
  deviceNotConnected: '待连接',
  deviceConnecting: '连接中...',
  actionDisconnect: '断开',
  actionScanDevices: '扫描设备',

  labelFilteredVoltage: '实时滤波电压 (V)',
  labelFlowVelocity: '流速 (m/s)',
  actionStopMeasurement: '■ 停止数据采集',
  actionStartMeasurement: '▶ 开始测量记录',

  labelVelocityCurve: '流速实时动态曲线 (v-t)',
  labelSlidingWindow: '滑动窗口: 15秒',

  labelCalibrationTitle: '核心系统标定 (U = k·v² + U₀)',
  labelZeroPointStep: '1. 零点 U₀ 提取 (静态底噪)',
  labelCurrentU0Prefix: '当前 U₀: ',
  actionExtractVoltage: '提取当前电压',
  labelKStep: '2. 综合响应系数 k 标定',
  radioTheoretical: '理论参数法',
  radioEmpirical: '多点拟合法',
  actionGenerateK: '生成理论系数值 k',
  actionFitK: '最小二乘法拟合系统 k',
  labelActiveKPrefix: '当前生效系统系数 k = ',

  paramBeamLength: '梁长 L (mm)',
  paramBeamWidth: '梁宽 b (mm)',
  paramBeamThickness: '梁厚 h (mm)',
  paramYoungsModulus: '模量 E (Pa)',
  paramDensity: '密度 ρ (kg/m³)',
  paramDragCoefficient: '阻力系数 Cd',
  paramBridgeExcitation: '桥压 Eb (V)',
  paramGaugeFactor: '应变灵敏度 K',
  paramAmplifierGain: '放大器增益 G',

  pnameBeamLength: '梁长 L',
  pnameBeamWidth: '梁宽 b',
  pnameBeamThickness: '梁厚 h',
  pnameYoungsModulus: '模量 E',
  pnameDensity: '密度 ρ',
  pnameDragCoefficient: '阻力系数 Cd',
  pnameBridgeExcitation: '桥压 Eb',
  pnameGaugeFactor: '应变灵敏度 K',
  pnameAmplifierGain: '增益 G',

  labelReferenceVelocity: '标准流速 v (m/s)',
  labelMeasuredVoltage: '实测电压 U (V)',
  placeholderVelocity: '输入真实流速 v',
  placeholderVoltage: '输入测得电压 U',

  dialogSelectDevice: '请选择您的采集设备',
  actionCancel: '取消',
  msgSearchingDevices: '正在搜索附近的蓝牙设备...',

  actionExportCsv: '导出时间轴记录数据 (CSV)',
  csvColTime: '时间(s)',
  csvColVelocity: '流速(m/s)',
  exportFileName: '物理流速数据_{0}.csv',
  msgNoData: '暂无测量数据',
  msgExporting: '正在导出CSV...',
  msgCsvGenerateFailedDetail: 'CSV 生成失败: {0}',
  msgExportSuccessTitle: '导出成功',
  msgExportSuccessContent: 'CSV 已保存至应用沙盒:\n{0}\n\n可点击「复制数据」后粘贴到电脑表格中。',
  actionCopyData: '复制数据',
  msgCopied: 'CSV 内容已复制到剪贴板',
  msgCopyFailed: '复制失败: {0}',

  msgInvalidVoltage: '电压数据无效，请先连接设备',
  msgU0Calibrated: '底噪 U₀ 已校准',
  msgParamInvalid: '{0} 无效',
  msgParamMustBePositive: '{0} 须为正数',
  msgParamError: '参数错误',
  msgTheoreticalKDone: '理论 k 计算完成',
  msgNeedTwoPoints: '需至少2组数据拟合',
  msgInvalidEmpiricalData: '存在无效数据，请检查输入',
  msgFitDataAbnormal: '数据异常无法拟合',
  msgPhysicsWarningTitle: '物理异常警告',
  msgPhysicsWarningContent: '系统对流速几乎无响应，k 趋于 0',
  msgFitSuccessTitle: '多点拟合成功',
  msgFitSuccessContent: '底噪电压 U₀ = {0} V\n系统系数 k = {1}',
  msgConfirm: '知道了',
  msgStartRecording: '开始采集记录',
  msgNoDeviceRetry: '未发现设备，请重试',
  msgScanStartFailedDetail: '启动扫描失败: {0}',
  msgEnablingBluetooth: '正在开启蓝牙，请稍后重试',
  msgConnectingTo: '正在连接 {0} ...',
  msgConnectFailedDetail: '连接失败: {0}',
  msgDisconnected: '已断开连接',
  msgDeviceDisconnected: '设备连接已断开',
  msgServiceNotFound: '未找到目标服务',
  msgCharacteristicNotFound: '未找到目标特征值',
  msgHandshakeOk: '握手成功，开始接收数据',
  msgEnableNotifyFailedDetail: '启用数据通知失败: {0}',
  msgGetServicesFailedDetail: '获取服务列表失败: {0}'
};

const EN: Texts = {
  screenTitle: 'Flow Velocity Measurement System',
  switchLanguage: '中文',

  deviceConnected: 'Connected',
  deviceNotConnected: 'Not Connected',
  deviceConnecting: 'Connecting...',
  actionDisconnect: 'Disconnect',
  actionScanDevices: 'Scan Devices',

  labelFilteredVoltage: 'Real-time Filtered Voltage (V)',
  labelFlowVelocity: 'Flow Velocity (m/s)',
  actionStopMeasurement: '■ Stop Data Acquisition',
  actionStartMeasurement: '▶ Start Measurement Recording',

  labelVelocityCurve: 'Real-time Velocity Curve (v–t)',
  labelSlidingWindow: 'Sliding Window: 15 s',

  labelCalibrationTitle: 'System Calibration (U = k·v² + U₀)',
  labelZeroPointStep: '1. Zero-point U₀ Extraction (Static Offset)',
  labelCurrentU0Prefix: 'Current U₀: ',
  actionExtractVoltage: 'Extract Current Voltage',
  labelKStep: '2. Sensitivity Coefficient k Calibration',
  radioTheoretical: 'Theoretical Parameter Method',
  radioEmpirical: 'Multipoint Least-squares Fitting',
  actionGenerateK: 'Generate Theoretical Coefficient k',
  actionFitK: 'Least-squares Fit of System k',
  labelActiveKPrefix: 'Active System Coefficient k = ',

  paramBeamLength: 'Beam Length L (mm)',
  paramBeamWidth: 'Beam Width b (mm)',
  paramBeamThickness: 'Beam Thickness h (mm)',
  paramYoungsModulus: 'Young\'s Modulus E (Pa)',
  paramDensity: 'Density ρ (kg/m³)',
  paramDragCoefficient: 'Drag Coefficient Cd',
  paramBridgeExcitation: 'Bridge Excitation Voltage Eb (V)',
  paramGaugeFactor: 'Gauge Factor Ks',
  paramAmplifierGain: 'Amplifier Gain G',

  pnameBeamLength: 'Beam Length L',
  pnameBeamWidth: 'Beam Width b',
  pnameBeamThickness: 'Beam Thickness h',
  pnameYoungsModulus: 'Young\'s Modulus E',
  pnameDensity: 'Density ρ',
  pnameDragCoefficient: 'Drag Coefficient Cd',
  pnameBridgeExcitation: 'Bridge Excitation Eb',
  pnameGaugeFactor: 'Gauge Factor Ks',
  pnameAmplifierGain: 'Amplifier Gain G',

  labelReferenceVelocity: 'Reference Velocity v (m/s)',
  labelMeasuredVoltage: 'Measured Voltage U (V)',
  placeholderVelocity: 'Enter reference velocity v',
  placeholderVoltage: 'Enter measured voltage U',

  dialogSelectDevice: 'Please Select Your Acquisition Device',
  actionCancel: 'Cancel',
  msgSearchingDevices: 'Searching for nearby Bluetooth devices...',

  actionExportCsv: 'Export Time-series Data (CSV)',
  csvColTime: 'Time (s)',
  csvColVelocity: 'Flow Velocity (m/s)',
  exportFileName: 'Flow_Velocity_Data_{0}.csv',
  msgNoData: 'No measurement data yet',
  msgExporting: 'Exporting CSV...',
  msgCsvGenerateFailedDetail: 'Failed to generate CSV: {0}',
  msgExportSuccessTitle: 'Export Succeeded',
  msgExportSuccessContent: 'CSV saved to the app sandbox:\n{0}\n\nTap "Copy Data" and paste it into a spreadsheet on your computer.',
  actionCopyData: 'Copy Data',
  msgCopied: 'CSV content copied to clipboard',
  msgCopyFailed: 'Copy failed: {0}',

  msgInvalidVoltage: 'Invalid voltage data, please connect the device first',
  msgU0Calibrated: 'Static offset U₀ calibrated',
  msgParamInvalid: '{0} is invalid',
  msgParamMustBePositive: '{0} must be positive',
  msgParamError: 'Invalid parameters',
  msgTheoreticalKDone: 'Theoretical k computed',
  msgNeedTwoPoints: 'At least 2 data points are required',
  msgInvalidEmpiricalData: 'Invalid data found, please check your input',
  msgFitDataAbnormal: 'Abnormal data, fitting failed',
  msgPhysicsWarningTitle: 'Physics Warning',
  msgPhysicsWarningContent: 'The system barely responds to velocity, k approaches 0',
  msgFitSuccessTitle: 'Multipoint Fitting Succeeded',
  msgFitSuccessContent: 'Static offset U₀ = {0} V\nSystem coefficient k = {1}',
  msgConfirm: 'OK',
  msgStartRecording: 'Recording started',
  msgNoDeviceRetry: 'No device found, please retry',
  msgScanStartFailedDetail: 'Failed to start scanning: {0}',
  msgEnablingBluetooth: 'Enabling Bluetooth, please retry shortly',
  msgConnectingTo: 'Connecting to {0} ...',
  msgConnectFailedDetail: 'Connection failed: {0}',
  msgDisconnected: 'Disconnected',
  msgDeviceDisconnected: 'Device connection lost',
  msgServiceNotFound: 'Target service not found',
  msgCharacteristicNotFound: 'Target characteristic not found',
  msgHandshakeOk: 'Handshake succeeded, receiving data',
  msgEnableNotifyFailedDetail: 'Failed to enable notifications: {0}',
  msgGetServicesFailedDetail: 'Failed to list services: {0}'
};

/** Text table for a language tag; anything other than 'en' yields Chinese. */
export function texts(lang: string): Texts {
  return lang === LANG_EN ? EN : ZH;
}

/** Replaces {0}, {1}, ... placeholders in a dictionary entry. */
export function fmt(template: string, ...args: string[]): string {
  let out: string = template;
  for (let i = 0; i < args.length; i++) {
    out = out.replace('{' + i.toString() + '}', args[i]);
  }
  return out;
}

function pad2(value: number): string {
  return value < 10 ? '0' + value.toString() : value.toString();
}

/** Timestamp used in the exported file name. */
export function formatExportTime(date: Date, lang: string): string {
  if (lang === LANG_EN) {
    return pad2(date.getMonth() + 1) + '-' + pad2(date.getDate()) + '_' +
      pad2(date.getHours()) + '-' + pad2(date.getMinutes());
  }
  return (date.getMonth() + 1).toString() + '月' + date.getDate().toString() + '日_' +
    date.getHours().toString() + '时' + date.getMinutes().toString() + '分';
}
