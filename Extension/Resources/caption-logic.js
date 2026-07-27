(function attachCaptionLogic(globalObject) {
  const visibleStatuses = new Set(["running"]);

  function normalizeSnapshot(raw) {
    const snapshot = raw && typeof raw === "object" ? raw : {};
    return {
      ok: snapshot.ok === true,
      text: typeof snapshot.text === "string" ? snapshot.text.trim() : "",
      isFinal: snapshot.isFinal === true,
      sequence: Number.isFinite(Number(snapshot.sequence)) ? Number(snapshot.sequence) : 0,
      updatedAt: Number.isFinite(Number(snapshot.updatedAt)) ? Number(snapshot.updatedAt) : 0,
      status: typeof snapshot.status === "string" ? snapshot.status : "idle",
      language: typeof snapshot.language === "string" ? snapshot.language : "zh-CN",
      error: typeof snapshot.error === "string" ? snapshot.error : ""
    };
  }

  function shouldShow(snapshot, now = Date.now(), staleAfterMs = 15_000) {
    return snapshot.ok &&
      visibleStatuses.has(snapshot.status) &&
      snapshot.text.length > 0 &&
      snapshot.updatedAt > 0 &&
      now - snapshot.updatedAt <= staleAfterMs;
  }

  function clampFontSize(value) {
    const numericValue = Number(value);
    if (!Number.isFinite(numericValue)) return 32;
    return Math.min(52, Math.max(20, Math.round(numericValue)));
  }

  globalObject.BiliCaptionLogic = {
    normalizeSnapshot,
    shouldShow,
    clampFontSize
  };
})(globalThis);

