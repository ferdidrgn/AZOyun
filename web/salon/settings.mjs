const iconOptions = [
  { id: 3, label: "Seramik" },
  { id: 8, label: "Oyun enerjisi · Varsayılan" },
  { id: 13, label: "Neon oyun" },
];

export function openSettings(main) {
  document.title = "Görünüm ayarları · AZ Oyun";
  main.innerHTML = `<section class="icon-settings surface stack" aria-labelledby="icon-settings-title">
    <div class="room-title"><div><p class="eyebrow">AZ OYUN</p><h1 id="icon-settings-title">Uygulama ikonu</h1></div><a class="button outline" href="/#oyunlar">Oyunlara dön</a></div>
    <p class="quiet">Beğendiğin AZ ikonunu seç. Seçimin bu tarayıcıda saklanır; sekme simgesi hemen güncellenir.</p>
    <div class="icon-choice-grid" role="group" aria-label="Uygulama ikonu seçimi">
      ${iconOptions.map(({ id, label }) => `<button class="icon-choice" type="button" data-icon-id="${id}" aria-pressed="false">
        <img src="/icons/az-icon-${id}.png" alt="" width="132" height="132"><span>${label}</span>
      </button>`).join("")}
    </div>
    <p class="quiet icon-settings-note">Seçim bu tarayıcıda saklanır. Ana ekrana eklenmiş web uygulamalarında yeni simgenin görünmesi tarayıcının manifest yenilemesine bağlıdır.</p>
    <p class="status" role="status" aria-live="polite"></p>
  </section>`;

  let selected = "8";
  try {
    const saved = localStorage.getItem("az-app-icon-v1");
    if (["3", "8", "13"].includes(saved)) selected = saved;
  } catch (_) {
    // Private browsing may disable storage; the default icon still works.
  }

  const apply = (id) => {
    for (const link of document.querySelectorAll('link[rel~="icon"], link[rel="apple-touch-icon"]')) {
      link.href = `/icons/az-icon-${id}.png`;
    }
    for (const icon of document.querySelectorAll(".brand-icon")) {
      icon.src = `/icons/az-icon-${id}.png`;
    }
    const manifest = document.querySelector('link[rel="manifest"]');
    if (manifest) manifest.href = `/manifest-${id}.json`;
    for (const button of main.querySelectorAll("[data-icon-id]")) {
      button.setAttribute("aria-pressed", String(button.dataset.iconId === id));
      button.classList.toggle("is-selected", button.dataset.iconId === id);
    }
  };

  apply(selected);
  main.querySelectorAll("[data-icon-id]").forEach((button) => {
    button.addEventListener("click", () => {
      selected = button.dataset.iconId;
      try { localStorage.setItem("az-app-icon-v1", selected); } catch (_) {}
      apply(selected);
      main.querySelector("[role=status]").textContent = "İkon seçimin kaydedildi.";
    });
  });
}
