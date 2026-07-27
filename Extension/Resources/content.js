(function startBilibiliCaptionOverlay() {
  const logic = globalThis.BiliCaptionLogic;
  if (!logic) return;

  let overlay;
  let captionText;
  let enabled = true;
  let fontSize = 32;
  let lastSequence = -1;
  let pollTimer;

  function hasVideo() {
    return Boolean(document.querySelector("video"));
  }

  function currentHost() {
    return document.fullscreenElement || document.body || document.documentElement;
  }

  function ensureOverlay() {
    if (!overlay) {
      overlay = document.createElement("div");
      overlay.id = "blc-caption-host";
      overlay.setAttribute("role", "status");
      overlay.setAttribute("aria-live", "polite");

      captionText = document.createElement("span");
      captionText.id = "blc-caption-text";
      overlay.appendChild(captionText);
    }

    const host = currentHost();
    if (overlay.parentNode !== host) host.appendChild(overlay);
    overlay.style.setProperty("--blc-font-size", `${fontSize}px`);
    return overlay;
  }

  function hideOverlay() {
    if (overlay) overlay.dataset.visible = "false";
  }

  function showDiagnostic(message) {
    const element = ensureOverlay();
    captionText.textContent = message;
    element.dataset.final = "false";
    element.dataset.visible = "true";
    element.dataset.diagnostic = "true";
  }

  function render(rawSnapshot) {
    const snapshot = logic.normalizeSnapshot(rawSnapshot);
    if (!enabled || !hasVideo() || !logic.shouldShow(snapshot)) {
      if (snapshot.error) {
        showDiagnostic(`B站实时字幕：${snapshot.error}`);
        return;
      }
      hideOverlay();
      return;
    }

    const element = ensureOverlay();
    element.dataset.diagnostic = "false";
    if (snapshot.sequence !== lastSequence) {
      captionText.textContent = snapshot.text;
      lastSequence = snapshot.sequence;
    }
    element.dataset.final = String(snapshot.isFinal);
    element.dataset.visible = "true";
  }

  async function poll() {
    if (document.visibilityState !== "visible" || !enabled || !hasVideo()) {
      hideOverlay();
      return;
    }

    try {
      const snapshot = await browser.runtime.sendMessage({ type: "caption:get" });
      render(snapshot);
    } catch (error) {
      showDiagnostic(`B站实时字幕已注入，但暂时取不到字幕：${error?.message ?? String(error)}`);
    }
  }

  async function loadPreferences() {
    const stored = await browser.storage.local.get({
      overlayEnabled: true,
      fontSize: 32
    });
    enabled = stored.overlayEnabled !== false;
    fontSize = logic.clampFontSize(stored.fontSize);
    if (!enabled) hideOverlay();
  }

  browser.storage.onChanged.addListener((changes, areaName) => {
    if (areaName !== "local") return;
    if (changes.overlayEnabled) enabled = changes.overlayEnabled.newValue !== false;
    if (changes.fontSize) fontSize = logic.clampFontSize(changes.fontSize.newValue);
    if (!enabled) hideOverlay();
    if (overlay) overlay.style.setProperty("--blc-font-size", `${fontSize}px`);
  });

  document.addEventListener("fullscreenchange", () => {
    if (overlay) ensureOverlay();
  });

  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState !== "visible") hideOverlay();
  });

  loadPreferences().finally(() => {
    if (hasVideo()) showDiagnostic("B站实时字幕已注入，等待 App 字幕数据…");
    poll();
    pollTimer = window.setInterval(poll, 450);
  });

  window.addEventListener("pagehide", () => window.clearInterval(pollTimer), { once: true });
})();
