<section class="build-catalog" aria-labelledby="build-title">
  <header class="build-heading">
    <div><small>Magic Kitty Survivor</small><h1 id="build-title">Билды</h1></div>
    <span class="build-cat" aria-hidden="true"></span>
  </header>
  <p class="build-status" role="status">Загружаем список билдов…</p>
  <button type="button" class="build-retry" hidden>Повторить</button>
  <div class="build-picker" hidden>
    <div class="build-tabs" role="tablist" aria-label="Тип билда">
      <button type="button" role="tab" id="tab-stable" data-type="stable">
        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2 3.5 5.5V11c0 5 3.4 8.6 8.5 11 5.1-2.4 8.5-6 8.5-11V5.5L12 2Z"/><path d="m8.5 11.7 2.3 2.3 4.9-5"/></svg>
        <span>Понюхать (Стабильные билды)</span><span class="build-count"></span>
      </button>
      <button type="button" role="tab" id="tab-test" data-type="test">
        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M8 3h8m-6 0v6L3.5 18.5A1.6 1.6 0 0 0 5 21h14a1.6 1.6 0 0 0 1.5-2.5L14 9V3M7 14h10"/></svg>
        <span>Понюхать (Тестовые билды)</span><span class="build-count"></span>
      </button>
      <button type="button" role="tab" id="tab-all" data-type="all">
        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="m12 3 10 5-10 5L2 8zM2 12l10 5 10-5M2 16l10 5 10-5"/></svg>
        <span>Какашки + бумажки (Все билды)</span><span class="build-count"></span>
      </button>
    </div>
  </div>
  <template class="build-row-template">
    <div class="build-row">
      <div class="build-meta"><strong></strong><time></time></div>
      <div class="build-info"></div>
      <button type="button" class="build-play">
        <svg viewBox="0 0 16 16" aria-hidden="true"><path fill="currentColor" d="M3 2.7A1.2 1.2 0 0 1 4.8 1.6l9 5.3a1.3 1.3 0 0 1 0 2.2l-9 5.3A1.2 1.2 0 0 1 3 13.3Z"/></svg>
        Играть
      </button>
    </div>
  </template>
  <template class="build-archive-template">
    <details class="build-archive">
      <summary>
        <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="4" width="18" height="5" rx="1"/><path d="M5 9v10a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V9M10 13h4"/></svg>
        Архив <span class="build-count"></span>
        <svg class="build-chevron" viewBox="0 0 24 24" aria-hidden="true"><path d="m6 9 6 6 6-6"/></svg>
      </summary>
    </details>
  </template>
</section>
