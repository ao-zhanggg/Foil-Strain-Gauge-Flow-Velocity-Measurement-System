#include <BLEDevice.h>
#include <BLEUtils.h>
#include <BLEServer.h>
#include <BLE2902.h>

// --- 硬件与 UUID 定义 ---
const int sensorPin = 4; 
#define SERVICE_UUID        "4fafc201-1fb5-459e-8fcc-c5c9c331914b"
#define CHARACTERISTIC_UUID "beb5483e-36e1-4688-b7f5-ea07361b26a8"

// --- 全局变量 ---
BLEServer* pServer = NULL;
BLECharacteristic* pCharacteristic = NULL;
bool deviceConnected = false;
bool oldDeviceConnected = false;

// --- 蓝牙事件回调 ---
class MyServerCallbacks: public BLEServerCallbacks {
    void onConnect(BLEServer* pServer) {
      deviceConnected = true;
      Serial.println(">>> 蓝牙状态: 已连接");
    };

    void onDisconnect(BLEServer* pServer) {
      deviceConnected = false;
      Serial.println(">>> 蓝牙状态: 已断开");
    }
};

void setup() {
  Serial.begin(115200);
  
  // 1. 硬件初始化
  analogReadResolution(12);       // 12位分辨率 (0-4095)
  analogSetAttenuation(ADC_11db); // 支持 0-3.1V 的量程

  // 2. 蓝牙 BLE 初始化
  BLEDevice::init("ESP32_Flow_Sensor");
  pServer = BLEDevice::createServer();
  pServer->setCallbacks(new MyServerCallbacks());

  // 创建服务
  BLEService *pService = pServer->createService(SERVICE_UUID);

  // 创建特征值: 必须包含 NOTIFY
  pCharacteristic = pService->createCharacteristic(
                      CHARACTERISTIC_UUID,
                      BLECharacteristic::PROPERTY_READ   |
                      BLECharacteristic::PROPERTY_WRITE  |
                      BLECharacteristic::PROPERTY_NOTIFY |
                      BLECharacteristic::PROPERTY_INDICATE
                    );

  // 为特征值添加描述符 (微信小程序订阅 Notify 的核心关键)
  pCharacteristic->addDescriptor(new BLE2902());

  // 启动服务
  pService->start();

  // 3. 配置广播 (解决苹果手机和部分安卓机搜不到的关键)
  BLEAdvertising *pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->setScanResponse(true);       // 设为 true 更有利于手机发现
  pAdvertising->setMinPreferred(0x06);       // 提高 iOS 兼容性的参数
  pAdvertising->setMinPreferred(0x12);
  
  BLEDevice::startAdvertising();
  Serial.println(">>> 广播已开启，等待手机连接...");
}

void loop() {
  // --- 1. 高频突发采样滤波 (彻底消除毛刺跳动) ---
  long sum = 0;
  int sampleCount = 50; // 瞬间连续采样 50 次
  
  for(int i = 0; i < sampleCount; i++) {
    sum += analogRead(sensorPin);
    // 每次间隔 2ms。50次总共耗时 100ms。
    // 100ms 刚好包含 5 个完整的 50Hz 市电周期，这能从物理上彻底抵消交变电磁场的干扰。
    delay(2); 
  }
  
  // 计算这 50 次的平均原始值
  float averageRaw = sum / (float)sampleCount;
  
  // 换算成电压 (3.3V 参考)
  float currentVoltage = (averageRaw / 4095.0) * 3.3;

  // --- 2. 蓝牙连接处理与发送 ---
  if (deviceConnected) {
    char txString[10];
    // 使用 3 位小数发送 (比如 "1.254")，为小程序后端的开方运算提供更高的精度
    dtostrf(currentVoltage, 1, 3, txString); 
    
    pCharacteristic->setValue(txString);
    pCharacteristic->notify(); // 推送给手机小程序
    
    Serial.printf("实时滤波电压: %s V\n", txString);
    
    // 采样已经耗时 100ms，这里再延时 100ms，
    // 保证整体以约 5Hz (200ms一帧) 的完美节奏向手机发数据，让曲线平滑滚动。
    delay(100); 
  }

  // --- 3. 断开重连机制 (解决断开后搜不到的重要逻辑) ---
  if (!deviceConnected && oldDeviceConnected) {
      delay(500); // 给蓝牙堆栈一点反应时间
      pServer->startAdvertising(); // 重新开启广播
      Serial.println(">>> 检测到断开，已重启广播");
      oldDeviceConnected = deviceConnected;
  }
  
  if (deviceConnected && !oldDeviceConnected) {
      oldDeviceConnected = deviceConnected;
  }

  // 未连接时仅串口输出，放慢输出速度方便人工读数
  if (!deviceConnected) {
    Serial.printf("等待连接... 当前硬件滤波电压: %.3f V\n", currentVoltage);
    delay(500);
  }
}