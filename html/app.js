const root = document.getElementById('prompt-root');
const wrapper = document.querySelector('.prompt-wrapper');
const keyText = document.getElementById('prompt-key-text');
const objectText = document.getElementById('prompt-object');
const actionText = document.getElementById('prompt-action');
const progressFill = document.getElementById('prompt-progress-fill');

function setVisible(visible) {
  if (!visible) {
    root.classList.add('prompt-hidden');
    return;
  }
  root.classList.remove('prompt-hidden');
}

window.addEventListener('message', (event) => {
  const data = event.data;
  if (!data || !data.action) return;

  if (data.action === 'hide') {
    setVisible(false);
    return;
  }

  if (data.action === 'show') {
    setVisible(true);

    keyText.textContent = data.key || 'E';
    objectText.textContent = data.objecttext || '';
    actionText.textContent = data.actiontext || '';

    const scale = data.scale || 1.0;

    wrapper.style.left = (data.x * 100) + '%';
    wrapper.style.top = (data.y * 100) + '%';
    wrapper.style.transform = `translate(-50%, -50%) scale(${scale})`;

    const canUse = !!data.canUse;
    const hold = !!data.hold;
    const progress = Math.max(0, Math.min(1, data.progress || 0));

    wrapper.dataset.canuse = String(canUse);
    wrapper.dataset.hold = String(hold);

    if (hold && canUse) {
      progressFill.style.opacity = '1';
      progressFill.style.width = (progress * 100) + '%';
    } else {
      progressFill.style.opacity = '0';
      progressFill.style.width = '0%';
    }
  }
});

/* ------------------------------------------------------------------
   Browser preview harness (safe in FiveM; does nothing unless controls exist)
------------------------------------------------------------------- */
(function previewHarness() {
  const ui = {
    key: document.getElementById('uiKey'),
    object: document.getElementById('uiObject'),
    action: document.getElementById('uiAction'),
    theme: document.getElementById('uiTheme'),
    scale: document.getElementById('uiScale'),
    progress: document.getElementById('uiProgress'),
    x: document.getElementById('uiX'),
    y: document.getElementById('uiY'),
    canUse: document.getElementById('uiCanUse'),
    hold: document.getElementById('uiHold'),
    hideUiBtn: document.getElementById('hideUiBtn'),
    resetBtn: document.getElementById('resetBtn'),
    showBtn: document.getElementById('showBtn'),
    hideBtn: document.getElementById('hideBtn'),
  };

  // If you're using this inside NUI without the panel, bail out.
  if (!ui.key) return;

  function sendShow() {
    window.postMessage({
      action: 'show',
      key: (ui.key.value || 'E').trim().slice(0, 2).toUpperCase(),
      objecttext: ui.object.value ?? '',
      actiontext: ui.action.value ?? '',
      scale: Number(ui.scale.value || 1),
      x: Number(ui.x.value || 0.5),
      y: Number(ui.y.value || 0.5),
      canUse: !!ui.canUse.checked,
      hold: !!ui.hold.checked,
      progress: Number(ui.progress.value || 0),
    }, '*');
  }

  function sendHide() {
    window.postMessage({ action: 'hide' }, '*');
  }

  function reset() {
    ui.key.value = 'E';
    ui.object.value = 'Object';
    ui.action.value = 'Interact';
    ui.theme.value = 'neon';
    ui.scale.value = '1';
    ui.progress.value = '0';
    ui.x.value = '0.5';
    ui.y.value = '0.5';
    ui.canUse.checked = true;
    ui.hold.checked = false;
    document.body.setAttribute('data-theme', 'neon');
    document.body.classList.remove('ui-hidden');
    ui.hideUiBtn.textContent = 'Hide UI (H)';
    sendShow();
  }

  // Update on change
  [
    ui.key, ui.object, ui.action, ui.scale, ui.progress, ui.x, ui.y, ui.canUse, ui.hold
  ].forEach(el => el.addEventListener('input', sendShow));

  ui.theme.addEventListener('change', () => {
    document.body.setAttribute('data-theme', ui.theme.value);
  });

  ui.showBtn.addEventListener('click', sendShow);
  ui.hideBtn.addEventListener('click', sendHide);

  ui.hideUiBtn.addEventListener('click', () => {
    document.body.classList.toggle('ui-hidden');
    ui.hideUiBtn.textContent = document.body.classList.contains('ui-hidden')
      ? 'Show UI (H)'
      : 'Hide UI (H)';
  });

  ui.resetBtn.addEventListener('click', reset);

  // Hotkeys (avoid when typing)
  window.addEventListener('keydown', (e) => {
    const t = (e.target?.tagName || '').toLowerCase();
    const typing = t === 'input' || t === 'textarea' || t === 'select';
    if (typing) return;

    const k = e.key.toLowerCase();
    if (k === 'h') {
      e.preventDefault();
      document.body.classList.toggle('ui-hidden');
      ui.hideUiBtn.textContent = document.body.classList.contains('ui-hidden')
        ? 'Show UI (H)'
        : 'Hide UI (H)';
    }
    if (k === 'p') {
      e.preventDefault();
      ui.hold.checked = !ui.hold.checked;
      sendShow();
    }
    if (k === 'c') {
      e.preventDefault();
      ui.canUse.checked = !ui.canUse.checked;
      sendShow();
    }
  });

  // Show by default in browser
  reset();
})();
