'use strict';
(() => {
  const source = '../../assets/avatars/designs/kyara_01_cute_b_iceblue.png';
  const underlay = '../../assets/avatars/studies/cute-b-01/cute_b_01_underlay_composite_trial.png';
  const recipes = Object.freeze({original: [source], composite: [underlay, source]});
  const canvas = document.querySelector('#preview');
  const fallback = document.querySelector('#fallback');
  const stage = document.querySelector('#stage');
  const status = document.querySelector('#status');
  let sequence = 0;
  const state = {displayed: 'original', pending: false, error: false};

  async function load(url) {
    const image = new Image();
    image.src = url;
    await image.decode();
    if (image.naturalWidth !== 1024 || image.naturalHeight !== 1536) throw new Error('Unexpected material size');
    return image;
  }

  async function render(id) {
    if (!Object.hasOwn(recipes, id)) return false;
    const request = ++sequence;
    state.pending = true;
    state.error = false;
    stage.setAttribute('aria-busy', 'true');
    status.textContent = '完成状態を準備しています。現在の完成画像を表示したまま待ちます。';
    try {
      // Neither the underlay nor an incomplete layer stack enters the visible DOM.
      const images = await Promise.all(recipes[id].map(load));
      if (request !== sequence) return false;
      const buffer = document.createElement('canvas');
      buffer.width = 1024;
      buffer.height = 1536;
      const context = buffer.getContext('2d');
      for (const image of images) context.drawImage(image, 0, 0);
      // Copy the complete frame in one synchronous operation, without clearing first.
      canvas.getContext('2d').globalCompositeOperation = 'copy';
      canvas.getContext('2d').drawImage(buffer, 0, 0);
      canvas.hidden = false;
      fallback.hidden = true;
      state.displayed = id;
      document.querySelector('#appearance').value = id;
      status.textContent = '髪と衣装がそろった完成状態を表示しています。';
      return true;
    } catch {
      if (request === sequence) {
        state.error = true;
        document.querySelector('#appearance').value = state.displayed;
        status.textContent = '切り替えられませんでした。直前の完成画像を表示しています。';
      }
      return false;
    } finally {
      if (request === sequence) {
        state.pending = false;
        stage.setAttribute('aria-busy', 'false');
      }
    }
  }
  document.querySelector('#appearance').addEventListener('change', event => { void render(event.target.value); });
  for (const id of ['dark', 'zoom']) document.querySelector('#' + id).addEventListener('change', event => stage.classList.toggle(id, event.target.checked));
  // Read-only state is exposed for the local browser checks; no saved user data.
  window.safePreview = Object.freeze({render, get state() { return {...state}; }});
})();
