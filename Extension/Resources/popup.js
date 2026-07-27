const enabledInput = document.querySelector("#enabled");
const fontSizeInput = document.querySelector("#font-size");
const fontSizeValue = document.querySelector("#font-size-value");
const statusElement = document.querySelector("#status");
const errorElement = document.querySelector("#error");
const openAppButton = document.querySelector("#open-app");

const statusLabels = {
  idle: "伴随应用未运行",
  requestingPermission: "等待系统权限",
  starting: "正在启动识别",
  running: "正在生成字幕",
  error: "需要在伴随应用中处理"
};

async function loadSettings() {
  const stored = await browser.storage.local.get({ overlayEnabled: true, fontSize: 32 });
  enabledInput.checked = stored.overlayEnabled !== false;
  fontSizeInput.value = String(stored.fontSize);
  fontSizeValue.value = `${stored.fontSize} px`;
}

async function refreshStatus() {
  const snapshot = await browser.runtime.sendMessage({ type: "caption:get" });
  statusElement.textContent = statusLabels[snapshot?.status] || "状态未知";
  const message = snapshot?.error || (!snapshot?.ok ? "无法连接伴随应用" : "");
  errorElement.textContent = message;
  errorElement.hidden = !message;
}

enabledInput.addEventListener("change", () => {
  browser.storage.local.set({ overlayEnabled: enabledInput.checked });
});

fontSizeInput.addEventListener("input", () => {
  const value = Number(fontSizeInput.value);
  fontSizeValue.value = `${value} px`;
  browser.storage.local.set({ fontSize: value });
});

openAppButton.addEventListener("click", async () => {
  const response = await browser.runtime.sendMessage({ type: "app:open" });
  if (!response?.ok) {
    errorElement.textContent = response?.error || "无法打开伴随应用";
    errorElement.hidden = false;
  }
});

Promise.all([loadSettings(), refreshStatus()]);

