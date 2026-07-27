const localCaptionURL = "http://127.0.0.1:47831/caption";

browser.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  if (message?.type === "caption:get") {
    fetch(localCaptionURL, { cache: "no-store" })
      .then((response) => response.json())
      .then((snapshot) => sendResponse(snapshot))
      .catch((error) => {
        sendResponse({
          ok: false,
          status: "error",
          error: `无法连接伴随应用。请确认 BiliLiveCaption App 已打开并开始识别。(${error?.message ?? String(error)})`
        });
      });
    return true;
  }

  if (message?.type === "app:open") {
    browser.tabs.create({ url: "bililivecaption://open" })
      .then(() => sendResponse({ ok: true }))
      .catch((error) => sendResponse({
        ok: false,
        error: `无法打开伴随应用：${error?.message ?? String(error)}`
      }));
    return true;
  }

  return false;
});
