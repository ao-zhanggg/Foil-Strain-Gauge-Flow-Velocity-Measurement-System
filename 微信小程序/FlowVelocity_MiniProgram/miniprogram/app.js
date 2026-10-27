// app.js
const i18n = require('./i18n/index.js');

App({
  onLaunch: function () {
    this.globalData = {
      // env 参数说明：
      // env 参数决定接下来小程序发起的云开发调用（wx.cloud.xxx）会请求到哪个云环境的资源
      // 此处请填入环境 ID, 环境 ID 可在微信开发者工具右上顶部工具栏点击云开发按钮打开获取
      env: "",
    };
    // 云开发是本模板的遗留能力，本实验完全不依赖它。
    // 之前 env 为空也强行 init，会在 onLaunch 里抛错，导致 appservice 起不来、整页白屏。
    if (!this.globalData.env) {
      return;
    }
    const t = i18n.texts(i18n.getLanguage());
    if (!wx.cloud) {
      console.error(t.logSdkTooOld);
      return;
    }
    try {
      wx.cloud.init({
        env: this.globalData.env,
        traceUser: true,
      });
    } catch (e) {
      console.error(t.logCloudInitFailed, e);
    }
  },
});
