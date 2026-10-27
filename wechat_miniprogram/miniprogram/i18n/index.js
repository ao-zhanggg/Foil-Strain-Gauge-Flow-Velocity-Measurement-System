// Bilingual interface text for the flow velocity measurement Mini Program.
//
// English wording follows the English paper (APS format), so the app, the
// Mini Program and the HarmonyOS build all use the same terminology
// (gauge factor Ks, reference velocity, sliding window, ... ).
//
// Usage:
//   const i18n = require('../../i18n/index');
//   this.setData({ t: i18n.texts(lang) });   // WXML reads {{t.someKey}}

const STORAGE_KEY = 'appLanguage';
const LANG_ZH = 'zh';
const LANG_EN = 'en';

const zh = {
  // Top bar
  screenTitle: '流速测量系统',
  switchLanguage: 'English',

  // Connection
  deviceConnected: '已连接',
  deviceNotConnected: '待连接',
  deviceConnecting: '连接中...',
  actionDisconnect: '断开',
  actionScanDevices: '扫描设备',

  // Real-time monitoring
  labelFilteredVoltage: '实时滤波电压 (V)',
  labelFlowVelocity: '流速 (m/s)',
  actionStopMeasurement: '■ 停止数据采集',
  actionStartMeasurement: '▶ 开始测量记录',

  // Chart
  labelVelocityCurve: '流速实时动态曲线 (v-t)',
  labelSlidingWindow: '滑动窗口: 15秒',

  // System calibration
  labelCalibrationTitle: '核心系统标定 (U = k·v² + U₀)',
  labelZeroPointStep: '1. 零点 U₀ 提取 (静态底噪)',
  labelCurrentU0Prefix: '当前 U₀: ',
  labelCurrentU0Suffix: ' V',
  actionExtractVoltage: '提取当前电压',
  labelKStep: '2. 综合响应系数 k 标定',
  radioTheoretical: '理论参数法',
  radioEmpirical: '多点拟合法',
  actionGenerateK: '生成理论系数值 k',
  actionFitK: '最小二乘法拟合系统 k',
  labelActiveKPrefix: '当前生效系统系数 k = ',

  // Theoretical parameters
  paramBeamLength: '梁长 L (mm)',
  paramBeamWidth: '梁宽 b (mm)',
  paramBeamThickness: '梁厚 h (mm)',
  paramYoungsModulus: '模量 E (Pa)',
  paramDensity: '密度 ρ (kg/m³)',
  paramDragCoefficient: '阻力系数 Cd',
  paramBridgeExcitation: '桥压 Eb (V)',
  paramGaugeFactor: '应变灵敏度 K',
  paramAmplifierGain: '放大器增益 G',

  // Short parameter names used in validation prompts
  pnameBeamLength: '梁长 L',
  pnameBeamWidth: '梁宽 b',
  pnameBeamThickness: '梁厚 h',
  pnameYoungsModulus: '模量 E',
  pnameDensity: '密度 ρ',
  pnameDragCoefficient: '阻力系数 Cd',
  pnameBridgeExcitation: '桥压 Eb',
  pnameGaugeFactor: '应变灵敏度 K',
  pnameAmplifierGain: '增益 G',

  // Multipoint fitting
  labelReferenceVelocity: '标准流速 v (m/s)',
  labelMeasuredVoltage: '实测电压 U (V)',
  placeholderVelocity: '输入真实流速 v',
  placeholderVoltage: '输入测得电压 U',

  // Device selection
  dialogSelectDevice: '请选择您的采集设备',
  actionCancel: '取消',
  msgSearchingDevices: '正在搜索附近的蓝牙设备...',

  // Data export
  actionExportCsv: '导出时间轴记录数据 (CSV)',
  csvColTime: '时间(s)',
  csvColVelocity: '流速(m/s)',
  exportFileName: '物理流速数据_{0}.csv',
  msgNoData: '暂无测量数据',
  msgExporting: '正在导出CSV...',
  msgCsvGenerateFailed: 'CSV生成失败',
  msgCsvGenerateFailedDetail: 'CSV 生成失败: {0}',
  msgExportSuccessTitle: '导出成功',
  msgExportSuccessContent: 'CSV 已保存至应用沙盒:\n{0}\n\n可点击「复制数据」后粘贴到电脑表格中。',
  actionCopyData: '复制数据',
  msgCopied: 'CSV 内容已复制到剪贴板',
  msgCopyFailed: '复制失败: {0}',

  // Console logs printed by app.js when the legacy cloud capability misfires
  logSdkTooOld: '请使用 2.2.3 或以上的基础库以使用云能力',
  logCloudInitFailed: '云开发初始化失败（本实验不依赖云功能，可忽略）',

  // Prompts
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
  msgScanStartFailed: '启动扫描失败',
  msgScanStartFailedDetail: '启动扫描失败: {0}',
  msgEnableBluetooth: '请开启手机蓝牙',
  msgEnablingBluetooth: '正在开启蓝牙，请稍后重试',
  msgConnecting: '连接设备中...',
  msgConnectingTo: '正在连接 {0} ...',
  msgConnectFailed: '连接失败',
  msgConnectFailedDetail: '连接失败: {0}',
  msgDisconnected: '已断开连接',
  msgDeviceDisconnected: '设备连接已断开',
  msgServiceNotFound: '未找到目标服务',
  msgGetServicesFailed: '获取服务列表失败',
  msgHandshakeOk: '握手成功，开始接收数据',
  msgEnableNotifyFailed: '启用数据通知失败',
  msgEnableNotifyFailedDetail: '启用数据通知失败: {0}',
  msgCharacteristicNotFound: '未找到目标特征值',
  msgGetCharacteristicsFailed: '获取特征值列表失败'
};

const en = {
  // Top bar
  screenTitle: 'Flow Velocity Measurement System',
  switchLanguage: '中文',

  // Connection
  deviceConnected: 'Connected',
  deviceNotConnected: 'Not Connected',
  deviceConnecting: 'Connecting...',
  actionDisconnect: 'Disconnect',
  actionScanDevices: 'Scan Devices',

  // Real-time monitoring
  labelFilteredVoltage: 'Real-time Filtered Voltage (V)',
  labelFlowVelocity: 'Flow Velocity (m/s)',
  actionStopMeasurement: '■ Stop Data Acquisition',
  actionStartMeasurement: '▶ Start Measurement Recording',

  // Chart
  labelVelocityCurve: 'Real-time Velocity Curve (v–t)',
  labelSlidingWindow: 'Sliding Window: 15 s',

  // System calibration
  labelCalibrationTitle: 'System Calibration (U = k·v² + U₀)',
  labelZeroPointStep: '1. Zero-point U₀ Extraction (Static Offset)',
  labelCurrentU0Prefix: 'Current U₀: ',
  labelCurrentU0Suffix: ' V',
  actionExtractVoltage: 'Extract Current Voltage',
  labelKStep: '2. Sensitivity Coefficient k Calibration',
  radioTheoretical: 'Theoretical Parameter Method',
  radioEmpirical: 'Multipoint Least-squares Fitting',
  actionGenerateK: 'Generate Theoretical Coefficient k',
  actionFitK: 'Least-squares Fit of System k',
  labelActiveKPrefix: 'Active System Coefficient k = ',

  // Theoretical parameters
  paramBeamLength: 'Beam Length L (mm)',
  paramBeamWidth: 'Beam Width b (mm)',
  paramBeamThickness: 'Beam Thickness h (mm)',
  paramYoungsModulus: 'Young\'s Modulus E (Pa)',
  paramDensity: 'Density ρ (kg/m³)',
  paramDragCoefficient: 'Drag Coefficient Cd',
  paramBridgeExcitation: 'Bridge Excitation Voltage Eb (V)',
  paramGaugeFactor: 'Gauge Factor Ks',
  paramAmplifierGain: 'Amplifier Gain G',

  // Short parameter names used in validation prompts
  pnameBeamLength: 'Beam Length L',
  pnameBeamWidth: 'Beam Width b',
  pnameBeamThickness: 'Beam Thickness h',
  pnameYoungsModulus: 'Young\'s Modulus E',
  pnameDensity: 'Density ρ',
  pnameDragCoefficient: 'Drag Coefficient Cd',
  pnameBridgeExcitation: 'Bridge Excitation Eb',
  pnameGaugeFactor: 'Gauge Factor Ks',
  pnameAmplifierGain: 'Amplifier Gain G',

  // Multipoint fitting
  labelReferenceVelocity: 'Reference Velocity v (m/s)',
  labelMeasuredVoltage: 'Measured Voltage U (V)',
  placeholderVelocity: 'Enter reference velocity v',
  placeholderVoltage: 'Enter measured voltage U',

  // Device selection
  dialogSelectDevice: 'Please Select Your Acquisition Device',
  actionCancel: 'Cancel',
  msgSearchingDevices: 'Searching for nearby Bluetooth devices...',

  // Data export
  actionExportCsv: 'Export Time-series Data (CSV)',
  csvColTime: 'Time (s)',
  csvColVelocity: 'Flow Velocity (m/s)',
  exportFileName: 'Flow_Velocity_Data_{0}.csv',
  msgNoData: 'No measurement data yet',
  msgExporting: 'Exporting CSV...',
  msgCsvGenerateFailed: 'Failed to generate CSV',
  msgCsvGenerateFailedDetail: 'Failed to generate CSV: {0}',
  msgExportSuccessTitle: 'Export Succeeded',
  msgExportSuccessContent: 'CSV saved to the app sandbox:\n{0}\n\nTap "Copy Data" and paste it into a spreadsheet on your computer.',
  actionCopyData: 'Copy Data',
  msgCopied: 'CSV content copied to clipboard',
  msgCopyFailed: 'Copy failed: {0}',

  // Console logs printed by app.js when the legacy cloud capability misfires
  logSdkTooOld: 'Please use base library 2.2.3 or above for cloud capabilities',
  logCloudInitFailed: 'CloudBase init failed (not needed for this experiment, safe to ignore)',

  // Prompts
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
  msgScanStartFailed: 'Failed to start scanning',
  msgScanStartFailedDetail: 'Failed to start scanning: {0}',
  msgEnableBluetooth: 'Please turn on Bluetooth',
  msgEnablingBluetooth: 'Enabling Bluetooth, please retry shortly',
  msgConnecting: 'Connecting to device...',
  msgConnectingTo: 'Connecting to {0} ...',
  msgConnectFailed: 'Connection failed',
  msgConnectFailedDetail: 'Connection failed: {0}',
  msgDisconnected: 'Disconnected',
  msgDeviceDisconnected: 'Device connection lost',
  msgServiceNotFound: 'Target service not found',
  msgGetServicesFailed: 'Failed to list services',
  msgHandshakeOk: 'Handshake succeeded, receiving data',
  msgEnableNotifyFailed: 'Failed to enable notifications',
  msgEnableNotifyFailedDetail: 'Failed to enable notifications: {0}',
  msgCharacteristicNotFound: 'Target characteristic not found',
  msgGetCharacteristicsFailed: 'Failed to list characteristics'
};

function normalize(lang) {
  return lang === LANG_EN ? LANG_EN : LANG_ZH;
}

/** Language reported by the system, used as the default before any choice. */
function systemLanguage() {
  try {
    const info = wx.getAppBaseInfo ? wx.getAppBaseInfo() : wx.getSystemInfoSync();
    return info && info.language ? info.language : LANG_ZH;
  } catch (e) {
    return LANG_ZH;
  }
}

/** Stored choice, falling back to the system language on first launch. */
function getLanguage() {
  try {
    const saved = wx.getStorageSync(STORAGE_KEY);
    if (saved === LANG_ZH || saved === LANG_EN) return saved;
  } catch (e) {
    // ignore and fall through to the system language
  }
  return /^zh/i.test(systemLanguage()) ? LANG_ZH : LANG_EN;
}

function setLanguage(lang) {
  const next = normalize(lang);
  try {
    wx.setStorageSync(STORAGE_KEY, next);
  } catch (e) {
    // storage is best effort; the in-memory choice still applies
  }
  return next;
}

function texts(lang) {
  return normalize(lang) === LANG_EN ? en : zh;
}

/** Replaces {0}, {1}, ... placeholders in a dictionary entry. */
function fmt(template, ...args) {
  return String(template).replace(/\{(\d+)\}/g, (match, index) =>
    args[index] === undefined ? match : String(args[index]));
}

/** Timestamp used in the exported file name. */
function formatExportTime(date, lang) {
  const pad = (value) => String(value).padStart(2, '0');
  if (normalize(lang) === LANG_EN) {
    return pad(date.getMonth() + 1) + '-' + pad(date.getDate()) + '_' +
      pad(date.getHours()) + '-' + pad(date.getMinutes());
  }
  return (date.getMonth() + 1) + '月' + date.getDate() + '日_' +
    date.getHours() + '时' + date.getMinutes() + '分';
}

module.exports = {
  LANG_ZH,
  LANG_EN,
  STORAGE_KEY,
  zh,
  en,
  getLanguage,
  setLanguage,
  systemLanguage,
  texts,
  fmt,
  formatExportTime
};
