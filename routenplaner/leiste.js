// Untere Leiste zum Wechseln zwischen den Bereichen der App.
//
// Eine Datei für alle Seiten, damit die Leiste überall gleich aussieht. Die
// Pfade werden aus der Adresse dieses Skripts abgeleitet, so funktioniert sie
// aus routenplaner/ ebenso wie aus routenplaner/fahrt/.
//
// Links nennen index.html ausdrücklich: die native Hülle liefert für
// Verzeichnis-Adressen sonst immer die Startseite aus.
//
// Eine Seite kann das Wegwechseln abfangen (die Aufzeichnung tut das, weil ein
// Seitenwechsel die laufende Ortung beendet):
//   window.FreieBahnLeiste.vorVerlassen = async () => true | false
(() => {
  const basis = new URL(".", document.currentScript.src);

  const BEREICHE = [
    {
      id: "navigation", pfad: "index.html", name: "Navigation",
      icon: '<path d="M12 21s-6.5-6.1-6.5-11a6.5 6.5 0 0 1 13 0c0 4.9-6.5 11-6.5 11z"/><circle cx="12" cy="10" r="2.4"/>',
    },
    {
      id: "aufzeichnen", pfad: "aufzeichnen/index.html", name: "Aufzeichnen",
      icon: '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="3.6" fill="currentColor" stroke="none"/>',
    },
    {
      id: "fahrt", pfad: "fahrt/index.html", name: "Auswerten",
      icon: '<path d="M4 20h16"/><path d="M7 16v-5"/><path d="M12 16V6"/><path d="M17 16v-8"/>',
    },
    {
      id: "ueber", pfad: "ueber/index.html", name: "Über",
      icon: '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5.5"/><circle cx="12" cy="7.8" r=".9" fill="currentColor" stroke="none"/>',
    },
  ];

  // Welcher Bereich ist offen? Am Unterordner hinter der Basis erkennbar.
  const rest = decodeURIComponent(location.pathname).slice(decodeURIComponent(basis.pathname).length);
  const aktiv = rest.startsWith("aufzeichnen/") ? "aufzeichnen"
              : rest.startsWith("fahrt/") ? "fahrt"
              : rest.startsWith("ueber/") ? "ueber" : "navigation";

  const stil = document.createElement("style");
  stil.textContent = `
    .fb-leiste {
      position: fixed; left: 0; right: 0; bottom: 0; z-index: 2000; /* über Leaflets Bedienelementen (1000) */
      display: flex; justify-content: center;
      padding: 0 env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left);
      background: color-mix(in srgb, var(--surface, #fff) 82%, transparent);
      -webkit-backdrop-filter: saturate(180%) blur(20px);
      backdrop-filter: saturate(180%) blur(20px);
      border-top: 0.5px solid var(--hairline, rgba(0,0,0,.12));
    }
    .fb-leiste a {
      flex: 1; max-width: 10rem; min-height: 49px;
      display: flex; flex-direction: column; align-items: center; justify-content: center;
      gap: 2px; padding: 6px 0 4px;
      color: var(--muted, #86868b); text-decoration: none;
      font: 500 10.5px/1.2 -apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", Roboto, sans-serif;
      letter-spacing: .01em;
      -webkit-tap-highlight-color: transparent;
    }
    .fb-leiste a[aria-current="page"] { color: var(--accent, #0071e3); }
    .fb-leiste a:not([aria-current="page"]):hover { color: var(--text, #1d1d1f); }
    .fb-leiste svg {
      width: 25px; height: 25px; fill: none; stroke: currentColor;
      stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round;
    }
    /* Platz schaffen, damit die Leiste nichts vom Seitenende verdeckt. */
    body.fb-mit-leiste { padding-bottom: calc(49px + 2.5rem + env(safe-area-inset-bottom)) !important; }
    @media print { .fb-leiste { display: none; } }
  `;
  document.head.append(stil);

  const nav = document.createElement("nav");
  nav.className = "fb-leiste";
  nav.setAttribute("aria-label", "Bereiche");
  nav.innerHTML = BEREICHE.map((b) =>
    `<a href="${new URL(b.pfad, basis).href}" data-bereich="${b.id}"` +
    `${b.id === aktiv ? ' aria-current="page"' : ""}>` +
    `<svg viewBox="0 0 24 24" aria-hidden="true">${b.icon}</svg>${b.name}</a>`).join("");

  const api = (window.FreieBahnLeiste = window.FreieBahnLeiste || {});
  nav.addEventListener("click", async (e) => {
    const a = e.target.closest("a");
    if (!a) return;
    e.preventDefault();
    if (a.dataset.bereich === aktiv && !location.search) return;
    if (api.vorVerlassen && !(await api.vorVerlassen())) return;
    location.href = a.href;
  });

  const einhaengen = () => { document.body.append(nav); document.body.classList.add("fb-mit-leiste"); };
  if (document.body) einhaengen();
  else document.addEventListener("DOMContentLoaded", einhaengen);
})();
