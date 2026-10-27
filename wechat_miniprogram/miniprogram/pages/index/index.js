// index.js
const i18n = require('../../i18n/index.js');

Page({
  data: {
    deviceConnected: false, deviceConnecting: false, isMeasuring: false, isScanning: false,
    voltage: "0.0000", velocity: "0.000",

    // 界面语言 'zh' | 'en'；t 为当前语言文案表，WXML 通过 {{t.xxx}} 读取
    lang: 'zh',
    t: {},
    
    // 定标参数体系
    param_u0: 0.0000, 
    param_k: "1.000000e+0", // 科学计数法，防零截断
    calibMode: 'theory', 
    
    // 理论典型参数预设
    param_L: 100.0, param_b: 10.0, param_h: 1.0, 
    param_E: 2e11,  param_rho: 1000, param_Cd: 1.1,
    param_Ebridge: 5.0, param_K: 2.0, param_Gain: 1000.0,
    
    empiricalPoints: [
      { v: '', u: '' }, { v: '', u: '' }, { v: '', u: '' },
      { v: '', u: '' }, { v: '', u: '' }
    ],
    deviceList: [], historyData: [] 
  },

  deviceId: '',
  targetServiceId: '4fafc201-1fb5-459e-8fcc-c5c9c331914b',
  targetCharacteristicId: 'beb5483e-36e1-4688-b7f5-ea07361b26a8',
  measureStartTime: 0, 

  onLoad() {
    this.applyLanguage(i18n.getLanguage());
  },

  // 一键切换中/英界面，选择会被记住
  toggleLanguage() {
    this.applyLanguage(this.data.lang === i18n.LANG_EN ? i18n.LANG_ZH : i18n.LANG_EN);
  },

  applyLanguage(lang) {
    const next = i18n.setLanguage(lang);
    const t = i18n.texts(next);
    this.setData({ lang: next, t });
    wx.setNavigationBarTitle({ title: t.screenTitle });
  },

  // 当前语言文案表
  dict() { return this.data.t; },

  onReady() { this.initCanvas(); },
  onUnload() { this.disconnectDevice(); },

  // ==========================================
  // 1. 核心定标算法
  // ==========================================
  calibrateU0() {
    const t = this.dict();
    let currentV = parseFloat(this.data.voltage);
    if (isNaN(currentV)) return wx.showToast({ title: t.msgInvalidVoltage, icon: 'none' });
    this.setData({ param_u0: currentV.toFixed(4) });
    wx.showToast({ title: t.msgU0Calibrated, icon: 'success' });
  },

  switchCalibMode(e) { this.setData({ calibMode: e.detail.value }); },

  calcTheoreticalK() {
    let t = this.dict(), d = this.data;
    const params = [
      { key: 'param_L', name: t.pnameBeamLength },
      { key: 'param_b', name: t.pnameBeamWidth },
      { key: 'param_h', name: t.pnameBeamThickness },
      { key: 'param_E', name: t.pnameYoungsModulus },
      { key: 'param_rho', name: t.pnameDensity },
      { key: 'param_Cd', name: t.pnameDragCoefficient },
      { key: 'param_Ebridge', name: t.pnameBridgeExcitation },
      { key: 'param_K', name: t.pnameGaugeFactor },
      { key: 'param_Gain', name: t.pnameAmplifierGain }
    ];
    for (let p of params) {
      let val = parseFloat(d[p.key]);
      if (isNaN(val)) return wx.showToast({ title: i18n.fmt(t.msgParamInvalid, p.name), icon: 'none' });
      if (val <= 0) return wx.showToast({ title: i18n.fmt(t.msgParamMustBePositive, p.name), icon: 'none' });
    }

    let L = d.param_L * 1e-3, b = d.param_b * 1e-3, h = d.param_h * 1e-3;
    let E = d.param_E, rho = d.param_rho, Cd = d.param_Cd;
    let Eb = d.param_Ebridge, K = d.param_K, G = d.param_Gain;

    let numerator = G * Eb * K * 3 * rho * Cd * L * b;
    let denominator = 2 * E * (h * h);
    if(denominator === 0) return wx.showToast({ title: t.msgParamError, icon: 'none' });
    
    let k = numerator / denominator;
    this.setData({ param_k: k.toExponential(6) });
    wx.showToast({ title: t.msgTheoreticalKDone, icon: 'success' });
  },

  onInputEmpirical(e) {
    const { index, field } = e.currentTarget.dataset;
    this.setData({ [`empiricalPoints[${index}].${field}`]: e.detail.value });
  },

  calcEmpiricalFit() {
    const t = this.dict();
    let points = this.data.empiricalPoints.filter(p => p.v !== '' && p.u !== '');
    if (points.length < 2) return wx.showToast({ title: t.msgNeedTwoPoints, icon: 'none' });

    let n = points.length, sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;
    for (let i = 0; i < n; i++) {
      let v = parseFloat(points[i].v), u = parseFloat(points[i].u);
      let x = v * v, y = u; // 核心：线性回归自变量为流速的平方
      sumX += x; sumY += y; sumXY += x * y; sumX2 += x * x;
    }

    let denominator = n * sumX2 - sumX * sumX;
    if (Math.abs(denominator) < 1e-12) return wx.showToast({ title: t.msgFitDataAbnormal, icon: 'none' });

    let k = (n * sumXY - sumX * sumY) / denominator;
    let u0 = (sumY - k * sumX) / n;

    if (Math.abs(k) < 1e-10) return wx.showModal({ title: t.msgPhysicsWarningTitle, content: t.msgPhysicsWarningContent, showCancel: false, confirmText: t.msgConfirm });

    this.setData({ param_k: k.toExponential(6), param_u0: u0.toFixed(4) });
    wx.showModal({ title: t.msgFitSuccessTitle, content: i18n.fmt(t.msgFitSuccessContent, u0.toFixed(4), k.toExponential(4)), showCancel: false, confirmText: t.msgConfirm });
  },

  calculateVelocity(vol) {
    let u = parseFloat(vol), u0 = parseFloat(this.data.param_u0), k = parseFloat(this.data.param_k);
    if (k === 0 || isNaN(k)) return "0.000";
    
    let v_square = (u - u0) / k; // 支持 k < 0 及反向形变的物理兼容
    if (v_square <= 0) return "0.000"; 
    
    return Math.sqrt(v_square).toFixed(3);
  },

  // ==========================================
  // 2. 交互控制与实时绘图
  // ==========================================
  toggleMeasurement() {
    if(!this.data.deviceConnected) return;
    let isMeasuring = !this.data.isMeasuring;
    this.setData({ isMeasuring });

    if (isMeasuring) {
      this.measureStartTime = Date.now();
      this.setData({ historyData: [], velocity: "0.000" });
      wx.showToast({ title: this.dict().msgStartRecording, icon: 'success' });
    }
  },

  initCanvas() {
    wx.createSelectorQuery().select('#vtCanvas').fields({ node: true, size: true }).exec((res) => {
      if (!res[0]) return;
      const canvas = res[0].node; const ctx = canvas.getContext('2d');
      // getSystemInfoSync 已废弃，优先用 wx.getWindowInfo 取 pixelRatio
      const dpr = wx.getWindowInfo ? wx.getWindowInfo().pixelRatio : wx.getSystemInfoSync().pixelRatio;
      canvas.width = res[0].width * dpr; canvas.height = res[0].height * dpr;
      ctx.scale(dpr, dpr); this.canvasWidth = res[0].width; this.canvasHeight = res[0].height;
      this.ctx = ctx; this.drawChart(); 
    });
  },

  drawChart() {
    if (!this.ctx) return;
    const ctx = this.ctx, width = this.canvasWidth, height = this.canvasHeight, data = this.data.historyData;
    ctx.clearRect(0, 0, width, height);
    
    ctx.strokeStyle = '#e5e7eb'; ctx.lineWidth = 1;
    ctx.beginPath(); ctx.moveTo(0, height); ctx.lineTo(width, height); ctx.stroke();
    if (data.length < 2) return;

    let currentTime = data[data.length - 1].t;
    let windowTime = 15.0; // 15秒动态滚动轴
    let minTime = Math.max(0, currentTime - windowTime);
    let maxV = Math.max(...data.map(d => parseFloat(d.v)), 2.0) * 1.2; 

    ctx.strokeStyle = '#10b981'; ctx.lineWidth = 2.5; ctx.lineJoin = 'round';
    ctx.beginPath();
    let started = false;

    for (let i = 0; i < data.length; i++) {
      let point = data[i];
      if (point.t < minTime) continue; 
      let x = ((point.t - minTime) / windowTime) * width;
      let y = height - (parseFloat(point.v) / maxV) * height;
      if (!started) { ctx.moveTo(x, y); started = true; } 
      else { ctx.lineTo(x, y); }
    }
    ctx.stroke();
  },

  // ==========================================
  // 3. 稳健蓝牙通信 (兼容 iOS 与二进制解析)
  // ==========================================
  toggleBluetooth() { this.data.deviceConnected ? this.disconnectDevice() : this.startConnect(); },

  startConnect() {
    this.setData({ isScanning: true, deviceList: [] });
    wx.openBluetoothAdapter({
      success: () => {
        wx.startBluetoothDevicesDiscovery({
          allowDuplicatesKey: true,
          success: () => {
            this._scanTimer = setTimeout(() => {
              this.stopScan();
              if (this.data.deviceList.length === 0) {
                wx.showToast({ title: this.dict().msgNoDeviceRetry, icon: 'none' });
              }
            }, 15000); // 15秒超时自动停止扫描
            // 只注册一次：重复注册会导致同一台设备被处理多次
            if (this._deviceFoundBound) return;
            this._deviceFoundBound = true;
            wx.onBluetoothDeviceFound((res) => {
              let list = this.data.deviceList;
              for (let device of res.devices) {
                if (device.name) {
                  let isExist = false;
                  for (let i = 0; i < list.length; i++) {
                    if (list[i].deviceId === device.deviceId) {
                      list[i].RSSI = device.RSSI; isExist = true; break;
                    }
                  }
                  if (!isExist) list.push(device);
                }
              }
              list.sort((a, b) => b.RSSI - a.RSSI);
              this.setData({ deviceList: list });
            });
          },
          fail: (err) => {
            this.setData({ isScanning: false });
            wx.showToast({ title: i18n.fmt(this.dict().msgScanStartFailedDetail, (err && err.errMsg) || ''), icon: 'none' });
          }
        });
      },
      fail: (err) => {
        this.setData({ isScanning: false });
        // errCode 10001：适配器正在开启/不可用，此时提示"稍后重试"比"请开启蓝牙"更准确
        const title = (err && err.errCode === 10001) ? this.dict().msgEnablingBluetooth : this.dict().msgEnableBluetooth;
        wx.showToast({ title, icon: 'none' });
      }
    });
  },

  stopScan() {
    clearTimeout(this._scanTimer);
    wx.stopBluetoothDevicesDiscovery();
    this.setData({ isScanning: false });
  },

  selectDevice(e) {
    this.deviceId = e.currentTarget.dataset.id;
    const picked = this.data.deviceList.filter(d => d.deviceId === this.deviceId)[0];
    const name = (picked && picked.name) || this.deviceId;
    this.stopScan(); 
    this.setData({ deviceConnecting: true });
    wx.showLoading({ title: i18n.fmt(this.dict().msgConnectingTo, name) });
    wx.createBLEConnection({
      deviceId: this.deviceId,
      success: () => {
        this.setData({ deviceConnected: true, deviceConnecting: false });
        this.watchConnectionState();
        setTimeout(() => { this.getServices(); }, 600); // 必须延迟以兼容 iOS 蓝牙枚举逻辑
      },
      fail: (err) => {
        wx.hideLoading();
        this.setData({ deviceConnecting: false });
        wx.showToast({ title: i18n.fmt(this.dict().msgConnectFailedDetail, (err && err.errMsg) || ''), icon: 'none' });
      }
    });
  },

  // 设备侧主动断开时也要把界面拉回未连接状态，否则会一直显示"已连接"
  watchConnectionState() {
    if (this._stateBound) return;
    this._stateBound = true;
    wx.onBLEConnectionStateChange((res) => {
      if (this.deviceId && res.deviceId === this.deviceId && !res.connected) {
        this.setData({ deviceConnected: false, deviceConnecting: false, isMeasuring: false });
        wx.showToast({ title: this.dict().msgDeviceDisconnected, icon: 'none' });
      }
    });
  },

  getServices() {
    wx.getBLEDeviceServices({
      deviceId: this.deviceId,
      success: (res) => {
        let actualServiceId = '';
        for (let i = 0; i < res.services.length; i++) {
          if (res.services[i].uuid.toUpperCase() === this.targetServiceId.toUpperCase()) {
            actualServiceId = res.services[i].uuid; break;
          }
        }
        if (actualServiceId) this.getCharacteristics(actualServiceId);
        else { wx.hideLoading(); wx.showToast({ title: this.dict().msgServiceNotFound, icon: 'none' }); }
      },
      fail: () => {
        wx.hideLoading();
        wx.showToast({ title: this.dict().msgGetServicesFailed, icon: 'none' });
      }
    });
  },

  getCharacteristics(actualServiceId) {
    wx.getBLEDeviceCharacteristics({
      deviceId: this.deviceId,
      serviceId: actualServiceId,
      success: (res) => {
        let actualCharId = '';
        for (let i = 0; i < res.characteristics.length; i++) {
          if (res.characteristics[i].uuid.toUpperCase() === this.targetCharacteristicId.toUpperCase()) {
            actualCharId = res.characteristics[i].uuid; break;
          }
        }
        if (actualCharId) {
          wx.hideLoading();
          wx.showToast({ title: this.dict().msgHandshakeOk, icon: 'success' });
          wx.notifyBLECharacteristicValueChange({
            state: true, deviceId: this.deviceId, serviceId: actualServiceId, characteristicId: actualCharId,
            success: () => this.onDataReceive(),
            fail: (err) => wx.showToast({ title: i18n.fmt(this.dict().msgEnableNotifyFailedDetail, (err && err.errMsg) || ''), icon: 'none' })
          });
        } else {
          wx.hideLoading();
          wx.showToast({ title: this.dict().msgCharacteristicNotFound, icon: 'none' });
        }
      },
      fail: () => {
        wx.hideLoading();
        wx.showToast({ title: this.dict().msgGetCharacteristicsFailed, icon: 'none' });
      }
    });
  },

  // 下位机两种输出都兼容：
  //   1) 4 字节二进制 IEEE 754 float32（小端）—— 旧固件
  //   2) ASCII 字符串（如 "3.300"，dtostrf 输出）—— ESP32-blueteeth.cpp
  // 无法解析时返回 null，由调用方丢弃该帧
  parseVoltage(buffer) {
    if (!buffer || buffer.byteLength === 0) return null;

    if (buffer.byteLength === 4) {
      let value = new DataView(buffer).getFloat32(0, true);
      return Number.isFinite(value) ? value : null;
    }

    let bytes = new Uint8Array(buffer), text = '';
    for (let i = 0; i < bytes.length; i++) text += String.fromCharCode(bytes[i]);
    let value = parseFloat(text.trim());
    return Number.isFinite(value) ? value : null;
  },

  disconnectDevice() {
    clearTimeout(this._scanTimer);
    const wasConnected = this.data.deviceConnected;
    if(this.deviceId) wx.closeBLEConnection({ deviceId: this.deviceId });
    wx.closeBluetoothAdapter(); // 强制清空微信缓存，保证下次必能搜到设备
    this.setData({ deviceConnected: false, deviceConnecting: false, isMeasuring: false, voltage: "0.0000", velocity: "0.000" });
    if (wasConnected) wx.showToast({ title: this.dict().msgDisconnected, icon: 'none' });
  },

  onDataReceive() {
    // 重连后会再次走到这里，重复注册会让同一帧数据被解析两次
    if (this._valueChangeBound) return;
    this._valueChangeBound = true;
    wx.onBLECharacteristicValueChange((res) => {
      let rawFloat = this.parseVoltage(res.value);
      if (rawFloat === null) return; // 容错拦截

      let currentVol = rawFloat.toFixed(4); 
      this.setData({ voltage: currentVol });

      if (this.data.isMeasuring) {
        let currentVel = this.calculateVelocity(rawFloat); // 直接使用最大内存精度计算
        this.setData({ velocity: currentVel });

        let history = this.data.historyData;
        let t = (Date.now() - this.measureStartTime) / 1000;
        history.push({ t: t, v: currentVel });
        if (history.length > 500) history.shift();
        
        this.setData({ historyData: history });
        this.drawChart();
      }
    });
  },

  // ==========================================
  // 4. 数据文件沙盒直出
  // ==========================================
  buildCsv() {
    const t = this.dict();
    let csvContent = '\ufeff' + t.csvColTime + ',' + t.csvColVelocity + '\n';
    this.data.historyData.forEach(item => { csvContent += `${item.t.toFixed(3)},${item.v}\n`; });
    return csvContent;
  },

  exportData() {
    const data = this.data.historyData;
    if (data.length === 0) return wx.showToast({ title: this.dict().msgNoData, icon: 'none' });

    const t = this.dict();
    wx.showLoading({ title: t.msgExporting });
    const csvContent = this.buildCsv();

    const fs = wx.getFileSystemManager(), now = new Date();
    const timeStr = i18n.formatExportTime(now, this.data.lang);
    const fileName = i18n.fmt(t.exportFileName, timeStr);
    const filePath = `${wx.env.USER_DATA_PATH}/${fileName}`;

    fs.writeFile({
      filePath: filePath, data: csvContent, encoding: 'utf8',
      success: () => {
        wx.hideLoading();
        wx.showModal({
          title: t.msgExportSuccessTitle,
          content: i18n.fmt(t.msgExportSuccessContent, fileName),
          cancelText: t.actionCopyData,   // 左键：复制到剪贴板
          confirmText: t.msgConfirm,      // 右键：直接分享文件
          success: (res) => {
            if (res.cancel) this.copyData();
            else wx.shareFileMessage({ filePath: filePath, fileName: fileName });
          }
        });
      },
      fail: (err) => {
        wx.hideLoading();
        wx.showToast({ title: i18n.fmt(t.msgCsvGenerateFailedDetail, (err && err.errMsg) || ''), icon: 'none' });
      }
    });
  },

  copyData() {
    if (this.data.historyData.length === 0) return wx.showToast({ title: this.dict().msgNoData, icon: 'none' });
    const t = this.dict();
    wx.setClipboardData({
      data: this.buildCsv(),
      success: () => wx.showToast({ title: t.msgCopied, icon: 'success' }),
      fail: (err) => wx.showToast({ title: i18n.fmt(t.msgCopyFailed, (err && err.errMsg) || ''), icon: 'none' })
    });
  }
});