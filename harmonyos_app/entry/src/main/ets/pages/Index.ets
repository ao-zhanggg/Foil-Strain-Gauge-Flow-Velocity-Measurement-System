import { ble, access, constant } from '@kit.ConnectivityKit';
import { BusinessError, pasteboard } from '@kit.BasicServicesKit';
import { promptAction } from '@kit.ArkUI';
import { fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { texts, fmt, formatExportTime, LANG_EN, Texts } from '../common/I18n';

// BLE 目标服务与特征值（与 ESP32 固件约定一致）
const TARGET_SERVICE_ID: string = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
const TARGET_CHAR_ID: string = 'beb5483e-36e1-4688-b7f5-ea07361b26a8';

// 经验拟合输入点
class EmpiricalPoint {
  v: string = '';
  u: string = '';
}

// 扫描到的蓝牙设备
class BleDeviceItem {
  deviceId: string = '';
  name: string = '';
  rssi: number = 0;
}

// 历史数据点（时间 s，流速 m/s）
class HistoryPoint {
  t: number = 0;
  v: number = 0;

  constructor(t: number, v: number) {
    this.t = t;
    this.v = v;
  }
}

@Entry
@Component
struct Index {
  // 界面语言：'zh' | 'en'，与 AppStorage 双向绑定，切换即刷新全部文案
  @StorageLink('appLanguage') lang: string = 'zh';

  @State deviceConnected: boolean = false;
  @State isMeasuring: boolean = false;
  @State isScanning: boolean = false;
  @State isConnecting: boolean = false;
  @State voltage: string = '0.0000';
  @State velocity: string = '0.000';

  // 定标参数体系
  @State paramU0: string = '0.0000';
  @State paramK: string = '1.000000e+0'; // 科学计数法，防零截断
  @State calibMode: string = 'theory';

  // 理论典型参数预设（输入框以字符串保存）
  @State pL: string = '100.0';
  @State pB: string = '10.0';
  @State pH: string = '1.0';
  @State pE: string = '2e11';
  @State pRho: string = '1000';
  @State pCd: string = '1.1';
  @State pEb: string = '5.0';
  @State pK: string = '2.0';
  @State pGain: string = '1000.0';

  @State empiricalPoints: EmpiricalPoint[] = [
    new EmpiricalPoint(), new EmpiricalPoint(), new EmpiricalPoint(),
    new EmpiricalPoint(), new EmpiricalPoint()
  ];
  @State deviceList: BleDeviceItem[] = [];

  private gattClient: ble.GattClientDevice | null = null;
  private deviceId: string = '';
  private measureStartTime: number = 0;
  private history: HistoryPoint[] = [];
  private scanTimeoutId: number = -1;
  private renderSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx2d: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.renderSettings);

  aboutToAppear(): void {
    // 记住上一次的语言选择（HarmonyOS 持久化存储，重启后仍生效）
    PersistentStorage.persistProp<string>('appLanguage', 'zh');
  }

  aboutToDisappear(): void {
    this.stopScan();
    this.cleanupConnection();
  }

  /** 当前语言文案表。 */
  private s(): Texts {
    return texts(this.lang);
  }

  /** 一键切换中/英界面。 */
  private toggleLanguage(): void {
    this.lang = this.lang === LANG_EN ? 'zh' : LANG_EN;
  }

  // ==========================================
  // 1. 核心定标算法（U = k·v² + U₀）
  // ==========================================
  private calibrateU0(): void {
    const currentV: number = parseFloat(this.voltage);
    if (Number.isNaN(currentV)) {
      promptAction.showToast({ message: this.s().msgInvalidVoltage });
      return;
    }
    this.paramU0 = currentV.toFixed(4);
    promptAction.showToast({ message: this.s().msgU0Calibrated });
  }

  // 解析正数参数，无效时弹提示并返回 null
  private parsePositive(value: string, name: string): number | null {
    const val: number = parseFloat(value);
    if (Number.isNaN(val)) {
      promptAction.showToast({ message: fmt(this.s().msgParamInvalid, name) });
      return null;
    }
    if (val <= 0) {
      promptAction.showToast({ message: fmt(this.s().msgParamMustBePositive, name) });
      return null;
    }
    return val;
  }

  private calcTheoreticalK(): void {
    const L0: number | null = this.parsePositive(this.pL, this.s().pnameBeamLength);
    if (L0 === null) {
      return;
    }
    const b0: number | null = this.parsePositive(this.pB, this.s().pnameBeamWidth);
    if (b0 === null) {
      return;
    }
    const h0: number | null = this.parsePositive(this.pH, this.s().pnameBeamThickness);
    if (h0 === null) {
      return;
    }
    const E: number | null = this.parsePositive(this.pE, this.s().pnameYoungsModulus);
    if (E === null) {
      return;
    }
    const rho: number | null = this.parsePositive(this.pRho, this.s().pnameDensity);
    if (rho === null) {
      return;
    }
    const Cd: number | null = this.parsePositive(this.pCd, this.s().pnameDragCoefficient);
    if (Cd === null) {
      return;
    }
    const Eb: number | null = this.parsePositive(this.pEb, this.s().pnameBridgeExcitation);
    if (Eb === null) {
      return;
    }
    const K: number | null = this.parsePositive(this.pK, this.s().pnameGaugeFactor);
    if (K === null) {
      return;
    }
    const G: number | null = this.parsePositive(this.pGain, this.s().pnameAmplifierGain);
    if (G === null) {
      return;
    }

    const L: number = L0 * 1e-3;
    const b: number = b0 * 1e-3;
    const h: number = h0 * 1e-3;

    // k = G·Eb·K·3·ρ·Cd·L·b / (2·E·h²)
    const numerator: number = G * Eb * K * 3 * rho * Cd * L * b;
    const denominator: number = 2 * E * (h * h);
    if (denominator === 0) {
      promptAction.showToast({ message: this.s().msgParamError });
      return;
    }
    const k: number = numerator / denominator;
    this.paramK = k.toExponential(6);
    promptAction.showToast({ message: this.s().msgTheoreticalKDone });
  }

  private calcEmpiricalFit(): void {
    const points: EmpiricalPoint[] = this.empiricalPoints.filter((p: EmpiricalPoint) => p.v !== '' && p.u !== '');
    if (points.length < 2) {
      promptAction.showToast({ message: this.s().msgNeedTwoPoints });
      return;
    }

    const n: number = points.length;
    let sumX: number = 0;
    let sumY: number = 0;
    let sumXY: number = 0;
    let sumX2: number = 0;
    for (let i = 0; i < n; i++) {
      const v: number = parseFloat(points[i].v);
      const u: number = parseFloat(points[i].u);
      if (Number.isNaN(v) || Number.isNaN(u)) {
        promptAction.showToast({ message: this.s().msgInvalidEmpiricalData });
        return;
      }
      const x: number = v * v; // 核心线性回归自变量为流速的平方
      const y: number = u;
      sumX += x;
      sumY += y;
      sumXY += x * y;
      sumX2 += x * x;
    }

    const denominator: number = n * sumX2 - sumX * sumX;
    if (Math.abs(denominator) < 1e-12) {
      promptAction.showToast({ message: this.s().msgFitDataAbnormal });
      return;
    }

    const k: number = (n * sumXY - sumX * sumY) / denominator;
    const u0: number = (sumY - k * sumX) / n;

    if (Math.abs(k) < 1e-10) {
      AlertDialog.show({
        title: this.s().msgPhysicsWarningTitle,
        message: this.s().msgPhysicsWarningContent,
        confirm: { value: this.s().msgConfirm, action: () => {} }
      });
      return;
    }

    this.paramK = k.toExponential(6);
    this.paramU0 = u0.toFixed(4);
    AlertDialog.show({
      title: this.s().msgFitSuccessTitle,
      message: fmt(this.s().msgFitSuccessContent, u0.toFixed(4), k.toExponential(4)),
      confirm: { value: this.s().msgConfirm, action: () => {} }
    });
  }

  private calculateVelocity(vol: number): string {
    const u: number = vol;
    const u0: number = parseFloat(this.paramU0);
    const k: number = parseFloat(this.paramK);
    if (k === 0 || Number.isNaN(k) || Number.isNaN(u0)) {
      return '0.000';
    }
    const vSquare: number = (u - u0) / k; // 支持 k < 0 及反向形变的物理兼容
    if (vSquare <= 0) {
      return '0.000';
    }
    return Math.sqrt(vSquare).toFixed(3);
  }

  // ==========================================
  // 2. 交互控制与实时绘图
  // ==========================================
  private toggleMeasurement(): void {
    if (!this.deviceConnected) {
      return;
    }
    this.isMeasuring = !this.isMeasuring;
    if (this.isMeasuring) {
      this.measureStartTime = Date.now();
      this.history = [];
      this.velocity = '0.000';
      promptAction.showToast({ message: this.s().msgStartRecording });
      this.drawChart();
    }
  }

  private drawChart(): void {
    const ctx: CanvasRenderingContext2D = this.ctx2d;
    const width: number = ctx.width;
    const height: number = ctx.height;
    if (width <= 0 || height <= 0) {
      return;
    }
    ctx.clearRect(0, 0, width, height);

    ctx.strokeStyle = '#e5e7eb';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(0, height);
    ctx.lineTo(width, height);
    ctx.stroke();

    const data: HistoryPoint[] = this.history;
    if (data.length < 2) {
      return;
    }

    const currentTime: number = data[data.length - 1].t;
    const windowTime: number = 15.0; // 15 秒动态滚动轴
    const minTime: number = Math.max(0, currentTime - windowTime);
    let maxV: number = 2.0;
    for (const d of data) {
      if (d.v > maxV) {
        maxV = d.v;
      }
    }
    maxV = maxV * 1.2;

    ctx.strokeStyle = '#10b981';
    ctx.lineWidth = 2.5;
    ctx.lineJoin = 'round';
    ctx.beginPath();
    let started: boolean = false;
    for (let i = 0; i < data.length; i++) {
      const point: HistoryPoint = data[i];
      if (point.t < minTime) {
        continue;
      }
      const x: number = ((point.t - minTime) / windowTime) * width;
      const y: number = height - (point.v / maxV) * height;
      if (!started) {
        ctx.moveTo(x, y);
        started = true;
      } else {
        ctx.lineTo(x, y);
      }
    }
    ctx.stroke();
  }

  // ==========================================
  // 3. 蓝牙通信（扫描 / 连接 / Notify 接收）
  // ==========================================
  private toggleBluetooth(): void {
    if (this.deviceConnected) {
      this.cleanupConnection();
      promptAction.showToast({ message: this.s().msgDisconnected });
    } else {
      this.startScan();
    }
  }

  private startScan(): void {
    this.isScanning = true;
    this.deviceList = [];
    try {
      if (access.getState() !== access.BluetoothState.STATE_ON) {
        access.enableBluetooth();
        this.isScanning = false;
        promptAction.showToast({ message: this.s().msgEnablingBluetooth, duration: 2500 });
        return;
      }
      ble.on('BLEDeviceFind', this.onDeviceFound);
      ble.startBLEScan([], {
        interval: 0,
        dutyMode: ble.ScanDuty.SCAN_MODE_LOW_LATENCY,
        matchMode: ble.MatchMode.MATCH_MODE_AGGRESSIVE
      });
      this.scanTimeoutId = setTimeout(() => {
        this.stopScan();
        if (this.deviceList.length === 0) {
          promptAction.showToast({ message: this.s().msgNoDeviceRetry });
        }
      }, 15000); // 15 秒超时自动停止扫描
    } catch (err) {
      this.isScanning = false;
      const e: BusinessError = err as BusinessError;
      promptAction.showToast({ message: fmt(this.s().msgScanStartFailedDetail, e.message) });
    }
  }

  private stopScan(): void {
    if (this.scanTimeoutId >= 0) {
      clearTimeout(this.scanTimeoutId);
      this.scanTimeoutId = -1;
    }
    try {
      ble.stopBLEScan();
      ble.off('BLEDeviceFind', this.onDeviceFound);
    } catch (err) {
      // 忽略蓝牙未开启等异常
    }
    this.isScanning = false;
  }

  private onDeviceFound = (results: Array<ble.ScanResult>): void => {
    const list: BleDeviceItem[] = this.deviceList.slice();
    for (const result of results) {
      if (!result.deviceName) {
        continue;
      }
      let exists: boolean = false;
      for (const item of list) {
        if (item.deviceId === result.deviceId) {
          item.rssi = result.rssi;
          exists = true;
          break;
        }
      }
      if (!exists) {
        const newItem: BleDeviceItem = new BleDeviceItem();
        newItem.deviceId = result.deviceId;
        newItem.name = result.deviceName;
        newItem.rssi = result.rssi;
        list.push(newItem);
      }
    }
    list.sort((a: BleDeviceItem, b: BleDeviceItem) => b.rssi - a.rssi);
    this.deviceList = list;
  }

  private selectDevice(item: BleDeviceItem): void {
    this.stopScan();
    this.deviceId = item.deviceId;
    this.isConnecting = true;
    try {
      this.gattClient = ble.createGattClientDevice(this.deviceId);
      this.gattClient.on('BLEConnectionStateChange', this.onConnStateChange);
      this.gattClient.connect();
      promptAction.showToast({ message: fmt(this.s().msgConnectingTo, item.name) });
    } catch (err) {
      this.isConnecting = false;
      const e: BusinessError = err as BusinessError;
      promptAction.showToast({ message: fmt(this.s().msgConnectFailedDetail, e.message) });
    }
  }

  private onConnStateChange = (state: ble.BLEConnectionChangeState): void => {
    if (state.state === constant.ProfileConnectionState.STATE_CONNECTED) {
      this.isConnecting = false;
      this.deviceConnected = true;
      setTimeout(() => {
        this.getServices();
      }, 600); // 延迟以兼容部分设备的蓝牙枚举逻辑
    } else if (state.state === constant.ProfileConnectionState.STATE_DISCONNECTED) {
      if (this.deviceConnected) {
        promptAction.showToast({ message: this.s().msgDeviceDisconnected });
      }
      this.isConnecting = false;
      this.cleanupConnection();
    }
  }

  private getServices(): void {
    if (!this.gattClient) {
      return;
    }
    this.gattClient.getServices().then((services: Array<ble.GattService>) => {
      let targetService: ble.GattService | null = null;
      for (const s of services) {
        if (s.serviceUuid.toUpperCase() === TARGET_SERVICE_ID.toUpperCase()) {
          targetService = s;
          break;
        }
      }
      if (!targetService) {
        promptAction.showToast({ message: this.s().msgServiceNotFound });
        return;
      }
      let targetChar: ble.BLECharacteristic | null = null;
      for (const c of targetService.characteristics) {
        if (c.characteristicUuid.toUpperCase() === TARGET_CHAR_ID.toUpperCase()) {
          targetChar = c;
          break;
        }
      }
      if (!targetChar) {
        promptAction.showToast({ message: this.s().msgCharacteristicNotFound });
        return;
      }
      const client: ble.GattClientDevice = this.gattClient!;
      client.on('BLECharacteristicChange', this.onCharChange);
      client.setCharacteristicChangeNotification(targetChar, true).then(() => {
        promptAction.showToast({ message: this.s().msgHandshakeOk });
      }).catch((err: BusinessError) => {
        promptAction.showToast({ message: fmt(this.s().msgEnableNotifyFailedDetail, err.message) });
      });
    }).catch((err: BusinessError) => {
      promptAction.showToast({ message: fmt(this.s().msgGetServicesFailedDetail, err.message) });
    });
  }

  private cleanupConnection(): void {
    if (this.gattClient) {
      try {
        this.gattClient.off('BLECharacteristicChange', this.onCharChange);
        this.gattClient.off('BLEConnectionStateChange', this.onConnStateChange);
        this.gattClient.disconnect();
        this.gattClient.close();
      } catch (err) {
        // 忽略清理异常
      }
      this.gattClient = null;
    }
    this.deviceConnected = false;
    this.isMeasuring = false;
    this.isConnecting = false;
    this.voltage = '0.0000';
    this.velocity = '0.000';
  }

  private onCharChange = (characteristic: ble.BLECharacteristic): void => {
    const buffer: ArrayBuffer | undefined = characteristic.characteristicValue;
    if (!buffer || buffer.byteLength !== 4) {
      return; // 容错拦截
    }
    // DataView 底层强解析 IEEE 754 浮点数（小端模式）
    const rawFloat: number = new DataView(buffer).getFloat32(0, true);
    this.voltage = rawFloat.toFixed(4);

    if (this.isMeasuring) {
      const currentVel: string = this.calculateVelocity(rawFloat);
      this.velocity = currentVel;

      const t: number = (Date.now() - this.measureStartTime) / 1000;
      this.history.push(new HistoryPoint(t, parseFloat(currentVel)));
      if (this.history.length > 500) {
        this.history.shift();
      }
      this.drawChart();
    }
  }

  // ==========================================
  // 4. CSV 数据导出
  // ==========================================
  private buildCsv(): string {
    let csvContent: string = '\ufeff' + this.s().csvColTime + ',' + this.s().csvColVelocity + '\n';
    for (const item of this.history) {
      csvContent += item.t.toFixed(3) + ',' + item.v.toFixed(3) + '\n';
    }
    return csvContent;
  }

  private exportData(): void {
    if (this.history.length === 0) {
      promptAction.showToast({ message: this.s().msgNoData });
      return;
    }
    const csvContent: string = this.buildCsv();
    const now: Date = new Date();
    const timeStr: string = formatExportTime(now, this.lang);
    const fileName: string = fmt(this.s().exportFileName, timeStr);
    const context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
    const filePath: string = context.filesDir + '/' + fileName;

    try {
      const file: fs.File = fs.openSync(filePath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      fs.writeSync(file.fd, csvContent);
      fs.closeSync(file);
      AlertDialog.show({
        title: this.s().msgExportSuccessTitle,
        message: fmt(this.s().msgExportSuccessContent, filePath),
        primaryButton: {
          value: this.s().actionCopyData,
          action: () => {
            const data: pasteboard.PasteData =
              pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, csvContent);
            pasteboard.getSystemPasteboard().setData(data).then(() => {
              promptAction.showToast({ message: this.s().msgCopied });
            }).catch((err: BusinessError) => {
              promptAction.showToast({ message: fmt(this.s().msgCopyFailed, err.message) });
            });
          }
        },
        secondaryButton: {
          value: this.s().msgConfirm,
          action: () => {
          }
        }
      });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      promptAction.showToast({ message: fmt(this.s().msgCsvGenerateFailedDetail, e.message) });
    }
  }

  // ==========================================
  // 5. 界面构建
  // ==========================================
  @Builder
  ParamInput(label: string, value: string, onInput: (v: string) => void) {
    Column({ space: 4 }) {
      Text(label)
        .fontSize(12)
        .fontColor('#6b7280')
        .fontWeight(FontWeight.Medium)
      TextInput({ text: value })
        .fontSize(14)
        .fontColor('#3b82f6')
        .fontWeight(FontWeight.Bold)
        .textAlign(TextAlign.End)
        .backgroundColor('#f9fafb')
        .padding({ left: 8, right: 8, top: 6, bottom: 6 })
        .borderRadius(6)
        .onChange((v: string) => onInput(v))
    }
    .alignItems(HorizontalAlign.Start)
    .padding(6)
    .backgroundColor('#f9fafb')
    .borderRadius(6)
  }

  @Builder
  MiniButton(label: string, bgColor: string, onTap: () => void) {
    Button(label)
      .fontSize(13)
      .fontColor(Color.White)
      .fontWeight(FontWeight.Bold)
      .backgroundColor(bgColor)
      .borderRadius(6)
      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
      .height(36)
      .onClick(() => onTap())
  }

  @Builder
  DeviceItem(item: BleDeviceItem) {
    Row() {
      Column({ space: 2 }) {
        Text(item.name)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#3b82f6')
        Text(item.deviceId)
          .fontSize(10)
          .fontColor('#9ca3af')
          .fontFamily('monospace')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(item.rssi + ' dBm')
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(item.rssi > -60 ? '#10b981' : '#9ca3af')
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
    .padding({ top: 12, bottom: 12 })
    .border({ width: { bottom: 1 }, color: { bottom: '#f0f0f0' } })
    .onClick(() => this.selectDevice(item))
  }

  build() {
    Stack() {
      // 主页面
      Scroll() {
        Column({ space: 12 }) {
          // ===== 顶部标题 + 一键切换语言 =====
          Row() {
            Text(this.s().screenTitle)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1f2937')
              .layoutWeight(1)
            Button(this.s().switchLanguage)
              .fontSize(13)
              .fontColor('#3b82f6')
              .fontWeight(FontWeight.Bold)
              .backgroundColor('#eef2ff')
              .border({ width: 1, color: '#dbe4ff' })
              .borderRadius(6)
              .height(34)
              .padding({ left: 14, right: 14 })
              .onClick(() => this.toggleLanguage())
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .alignItems(VerticalAlign.Center)

          // ===== 状态卡片 =====
          Row() {
            Row({ space: 8 }) {
              Circle()
                .width(10)
                .height(10)
                .fill(this.deviceConnected ? '#10b981' : '#9ca3af')
              Text(this.deviceConnected ? this.s().deviceConnected : (this.isConnecting ? this.s().deviceConnecting : this.s().deviceNotConnected))
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
            }

            Button(this.deviceConnected ? this.s().actionDisconnect : this.s().actionScanDevices)
              .fontSize(13)
              .fontColor(Color.White)
              .fontWeight(FontWeight.Bold)
              .backgroundColor(this.deviceConnected ? '#ef4444' : '#3b82f6')
              .borderRadius(6)
              .height(36)
              .padding({ left: 16, right: 16 })
              .onClick(() => this.toggleBluetooth())
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .alignItems(VerticalAlign.Center)

          // ===== 实时监测卡片 =====
          Column({ space: 16 }) {
            Row() {
              Column({ space: 6 }) {
                Text(this.s().labelFilteredVoltage)
                  .fontSize(13)
                  .fontColor('#6b7280')
                  .fontWeight(FontWeight.Bold)
                Text(this.voltage)
                  .fontSize(34)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#3b82f6')
                  .fontFamily('monospace')
              }

              Column({ space: 6 }) {
                Text(this.s().labelFlowVelocity)
                  .fontSize(13)
                  .fontColor('#6b7280')
                  .fontWeight(FontWeight.Bold)
                Text(this.isMeasuring ? this.velocity : '--')
                  .fontSize(34)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.isMeasuring ? '#10b981' : '#9ca3af')
                  .fontFamily('monospace')
              }
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceAround)

            Button(this.isMeasuring ? this.s().actionStopMeasurement : this.s().actionStartMeasurement)
              .fontSize(16)
              .fontColor(Color.White)
              .fontWeight(FontWeight.Bold)
              .backgroundColor(this.isMeasuring ? '#ef4444' : '#10b981')
              .borderRadius(8)
              .width('100%')
              .height(44)
              .enabled(this.deviceConnected)
              .opacity(this.deviceConnected ? 1 : 0.5)
              .onClick(() => this.toggleMeasurement())
          }
          .width('100%')

          // ===== v-t 曲线卡片 =====
          Column({ space: 10 }) {
            Row() {
              Text(this.s().labelVelocityCurve)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
                .border({ width: { left: 3 }, color: { left: '#3b82f6' } })
                .padding({ left: 8 })
                .layoutWeight(1)
              Text(this.s().labelSlidingWindow)
                .fontSize(11)
                .fontColor('#9ca3af')
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceBetween)
            .alignItems(VerticalAlign.Bottom)

            Canvas(this.ctx2d)
              .width('100%')
              .height(200)
              .backgroundColor('#fafafa')
              .borderRadius(6)
              .border({ width: 1, color: '#f0f0f0' })
              .onReady(() => {
                this.drawChart();
              })
          }
          .width('100%')

          // ===== 标定卡片 =====
          Column({ space: 16 }) {
            Text(this.s().labelCalibrationTitle)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333333')
              .border({ width: { left: 3 }, color: { left: '#3b82f6' } })
              .padding({ left: 8 })

            // 步骤 1：零点提取
            Column({ space: 10 }) {
              Text(this.s().labelZeroPointStep)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor('#4b5563')
              Row() {
                Text() {
                  Span(this.s().labelCurrentU0Prefix)
                    .fontSize(13)
                    .fontColor('#6b7280')
                  Span(this.paramU0 + ' V')
                    .fontSize(13)
                    .fontColor('#3b82f6')
                    .fontWeight(FontWeight.Bold)
                }
                .layoutWeight(1)
                Button(this.s().actionExtractVoltage)
                  .fontSize(12)
                  .fontColor(Color.White)
                  .fontWeight(FontWeight.Bold)
                  .backgroundColor('#8b5cf6')
                  .borderRadius(6)
                  .height(32)
                  .padding({ left: 12, right: 12 })
                  .onClick(() => this.calibrateU0())
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
              .alignItems(VerticalAlign.Center)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .border({ width: { top: 1 }, color: { top: '#e5e7eb' } })
            .padding({ top: 12 })

            // 步骤 2：k 标定
            Column({ space: 12 }) {
              Text(this.s().labelKStep)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor('#4b5563')

              Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center }) {
                Row({ space: 6 }) {
                  Radio({ value: 'theory', group: 'calib' })
                    .checked(this.calibMode === 'theory')
                    .radioStyle({ checkedBackgroundColor: '#3b82f6' })
                    .onChange((checked: boolean) => {
                      if (checked) {
                        this.calibMode = 'theory';
                      }
                    })
                  Text(this.s().radioTheoretical)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#555555')
                }
                .margin({ right: 20, bottom: 6 })
                Row({ space: 6 }) {
                  Radio({ value: 'empirical', group: 'calib' })
                    .checked(this.calibMode === 'empirical')
                    .radioStyle({ checkedBackgroundColor: '#3b82f6' })
                    .onChange((checked: boolean) => {
                      if (checked) {
                        this.calibMode = 'empirical';
                      }
                    })
                  Text(this.s().radioEmpirical)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#555555')
                }
                .margin({ bottom: 6 })
              }
              .justifyContent(FlexAlign.SpaceAround)

              if (this.calibMode === 'theory') {
                Grid() {
                  GridItem() {
                    this.ParamInput(this.s().paramBeamLength, this.pL, (v: string) => {
                      this.pL = v;
                    })
                  }
                  GridItem() {
                    this.ParamInput(this.s().paramBeamWidth, this.pB, (v: string) => {
                      this.pB = v;
                    })
                  }
                  GridItem() {
                    this.ParamInput(this.s().paramBeamThickness, this.pH, (v: string) => {
                      this.pH = v;
                    })
                  }
                  GridItem() {
                    this.ParamInput(this.s().paramYoungsModulus, this.pE, (v: string) => {
                      this.pE = v;
                    })
                  }
                  GridItem() {
                    this.ParamInput(this.s().paramDensity, this.pRho, (v: string) => {
                      this.pRho = v;
                    })
                  }
                  GridItem() {
                    this.ParamInput(this.s().paramDragCoefficient, this.pCd, (v: string) => {
                      this.pCd = v;
                    })
                  }
                  GridItem() {
                    this.ParamInput(this.s().paramBridgeExcitation, this.pEb, (v: string) => {
                      this.pEb = v;
                    })
                  }
                  GridItem() {
                    this.ParamInput(this.s().paramGaugeFactor, this.pK, (v: string) => {
                      this.pK = v;
                    })
                  }
                  GridItem() {
                    this.ParamInput(this.s().paramAmplifierGain, this.pGain, (v: string) => {
                      this.pGain = v;
                    })
                  }
                }
                .columnsTemplate('1fr 1fr')
                .rowsGap(8)
                .columnsGap(8)
                .width('100%')

                Button(this.s().actionGenerateK)
                  .fontSize(14)
                  .fontColor(Color.White)
                  .fontWeight(FontWeight.Bold)
                  .backgroundColor('#3b82f6')
                  .borderRadius(6)
                  .width('100%')
                  .height(40)
                  .margin({ top: 8 })
                  .onClick(() => this.calcTheoreticalK())
              }

              if (this.calibMode === 'empirical') {
                Column({ space: 8 }) {
                  Row() {
                    Text(this.s().labelReferenceVelocity)
                      .fontSize(12)
                      .fontColor('#6b7280')
                      .fontWeight(FontWeight.Bold)
                    Text(this.s().labelMeasuredVoltage)
                      .fontSize(12)
                      .fontColor('#6b7280')
                      .fontWeight(FontWeight.Bold)
                  }
                  .width('100%')
                  .justifyContent(FlexAlign.SpaceAround)

                  ForEach(this.empiricalPoints, (item: EmpiricalPoint, index: number) => {
                    Row({ space: 10 }) {
                      Text((index + 1).toString())
                        .fontSize(12)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#4b5563')
                        .width(22)
                        .height(22)
                        .textAlign(TextAlign.Center)
                        .backgroundColor('#e5e7eb')
                        .borderRadius(11)
                      TextInput({ text: item.v, placeholder: this.s().placeholderVelocity })
                        .fontSize(13)
                        .fontColor('#3b82f6')
                        .fontWeight(FontWeight.Bold)
                        .textAlign(TextAlign.Center)
                        .height(36)
                        .border({ width: 1, color: '#d1d5db' })
                        .borderRadius(6)
                        .layoutWeight(1)
                        .onChange((value: string) => {
                          this.empiricalPoints[index].v = value;
                        })
                      TextInput({ text: item.u, placeholder: this.s().placeholderVoltage })
                        .fontSize(13)
                        .fontColor('#3b82f6')
                        .fontWeight(FontWeight.Bold)
                        .textAlign(TextAlign.Center)
                        .height(36)
                        .border({ width: 1, color: '#d1d5db' })
                        .borderRadius(6)
                        .layoutWeight(1)
                        .onChange((value: string) => {
                          this.empiricalPoints[index].u = value;
                        })
                    }
                    .width('100%')
                    .alignItems(VerticalAlign.Center)
                  }, (item: EmpiricalPoint, index: number) => index.toString())

                  Button(this.s().actionFitK)
                    .fontSize(14)
                    .fontColor(Color.White)
                    .fontWeight(FontWeight.Bold)
                    .backgroundColor('#3b82f6')
                    .borderRadius(6)
                    .width('100%')
                    .height(40)
                    .margin({ top: 8 })
                    .onClick(() => this.calcEmpiricalFit())
                }
                .width('100%')
              }

              Text(this.s().labelActiveKPrefix + this.paramK)
                .fontSize(14)
                .fontColor('#10b981')
                .fontWeight(FontWeight.Bold)
                .width('100%')
                .textAlign(TextAlign.Center)
                .padding(10)
                .backgroundColor('#ecfdf5')
                .borderRadius(6)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .border({ width: { top: 1 }, color: { top: '#e5e7eb' } })
            .padding({ top: 12 })
          }
          .width('100%')

          // ===== 导出卡片 =====
          Button(this.s().actionExportCsv)
            .fontSize(14)
            .fontColor('#4b5563')
            .fontWeight(FontWeight.Bold)
            .backgroundColor('#f3f4f6')
            .border({ width: 1, color: '#e5e7eb' })
            .borderRadius(6)
            .width('100%')
            .height(42)
            .onClick(() => this.exportData())
        }
        .width('100%')
        .padding(14)
        .alignItems(HorizontalAlign.Start)
      }
      .scrollBar(BarState.Off)
      .width('100%')
      .height('100%')
      .align(Alignment.TopStart)
      .backgroundColor('#f0f2f5')

      // ===== 扫描设备弹窗 =====
      if (this.isScanning) {
        Column() {
          Column({ space: 12 }) {
            Row() {
              Text(this.s().dialogSelectDevice)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
                .layoutWeight(1)
              Button(this.s().actionCancel)
                .fontSize(12)
                .fontColor('#4b5563')
                .fontWeight(FontWeight.Bold)
                .backgroundColor('#f3f4f6')
                .border({ width: 1, color: '#e5e7eb' })
                .borderRadius(6)
                .height(30)
                .padding({ left: 12, right: 12 })
                .onClick(() => this.stopScan())
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceBetween)
            .alignItems(VerticalAlign.Center)
            .border({ width: { bottom: 1 }, color: { bottom: '#f0f0f0' } })
            .padding({ bottom: 10 })

            if (this.deviceList.length === 0) {
              Column({ space: 10 }) {
                LoadingProgress()
                  .width(28)
                  .height(28)
                  .color('#3b82f6')
                Text(this.s().msgSearchingDevices)
                  .fontSize(13)
                  .fontColor('#9ca3af')
              }
              .width('100%')
              .height(240)
              .justifyContent(FlexAlign.Center)
            } else {
              List({ space: 0 }) {
                ForEach(this.deviceList, (item: BleDeviceItem) => {
                  ListItem() {
                    this.DeviceItem(item)
                  }
                }, (item: BleDeviceItem) => item.deviceId)
              }
              .width('100%')
              .height(240)
              .scrollBar(BarState.Auto)
            }
          }
          .width('85%')
          .backgroundColor(Color.White)
          .borderRadius(12)
          .padding(16)
          .shadow({ radius: 20, color: 'rgba(0,0,0,0.25)' })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('rgba(0,0,0,0.6)')
        .onClick(() => this.stopScan())
      }
    }
    .width('100%')
    .height('100%')
  }
}
