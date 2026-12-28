async function loadSiteConfig() {
  try {
    const res = await fetch("./config.json", { cache: "no-store" });
    if (!res.ok) return;
    const cfg = await res.json();

    document.querySelectorAll("[data-cfg='version']").forEach((el) => {
      el.textContent = cfg.version;
    });
    document.querySelectorAll("[data-cfg='fedoraVersion']").forEach((el) => {
      el.textContent = cfg.fedoraVersion;
    });
    document.querySelectorAll("[data-cfg='isoSize']").forEach((el) => {
      el.textContent = cfg.isoSize;
    });
    document.querySelectorAll("[data-cfg='isoSha256']").forEach((el) => {
      el.textContent = cfg.isoSha256;
    });
    document.querySelectorAll("[data-cfg='updatedAt']").forEach((el) => {
      el.textContent = cfg.updatedAt;
    });

    const isoStatusEl = document.getElementById("iso-status");
    const isoBtn = document.getElementById("iso-download-btn");
    if (isoStatusEl && isoBtn) {
      if (cfg.isoUrl && cfg.isoUrl.trim() !== "") {
        isoStatusEl.textContent = "Disponible";
        isoStatusEl.classList.add("ready");
        isoBtn.href = cfg.isoUrl;
        isoBtn.textContent = `Télécharger ShivaOS ${cfg.version} (AMD/Intel)`;
        isoBtn.removeAttribute("aria-disabled");
        const nvBtn = document.getElementById("iso-nvidia-btn");
        if (nvBtn && cfg.isoNvidiaUrl && cfg.isoNvidiaUrl.trim() !== "") {
          nvBtn.href = cfg.isoNvidiaUrl;
          nvBtn.textContent = `Télécharger ShivaOS ${cfg.version} (NVIDIA)`;
          nvBtn.hidden = false;
        }
      } else {
        isoStatusEl.textContent = cfg.isoStatus || "Bientôt disponible";
        isoBtn.href = "#telecharger";
        isoBtn.textContent = "Utiliser le script d'installation";
      }
    }

    if (cfg.discordUrl) {
      document.querySelectorAll("[data-link='discord']").forEach((a) => (a.href = cfg.discordUrl));
    }
    if (cfg.repoUrl) {
      document.querySelectorAll("[data-link='repo']").forEach((a) => (a.href = cfg.repoUrl));
    }
    if (cfg.facebookUrl) {
      document.querySelectorAll("[data-link='facebook']").forEach((a) => (a.href = cfg.facebookUrl));
    }

    const logEl = document.getElementById("changelog-list");
    if (logEl && Array.isArray(cfg.changelog) && cfg.changelog.length > 0) {
      logEl.innerHTML = cfg.changelog
        .map(
          (entry) => `
          <div class="index-row">
            <div class="index-cat">
              ${escapeHtml(entry.version || "")}
              <span>${escapeHtml(entry.date || "")}${entry.tag ? " · " + escapeHtml(entry.tag) : ""}</span>
            </div>
            <div>
              <p class="index-desc">${escapeHtml(entry.notes || "")}</p>
            </div>
          </div>`
        )
        .join("");
    }
  } catch {
    // Fallback to static HTML defaults when opened via file://
  }
}

function escapeHtml(str) {
  return String(str)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function copyTextFallback(text) {
  const ta = document.createElement("textarea");
  ta.value = text;
  ta.setAttribute("readonly", "");
  ta.style.position = "fixed";
  ta.style.opacity = "0";
  document.body.appendChild(ta);
  ta.select();
  const ok = document.execCommand("copy");
  document.body.removeChild(ta);
  return ok;
}

function setupCopyButtons() {
  document.querySelectorAll(".copy-btn").forEach((btn) => {
    btn.addEventListener("click", async () => {
      const targetId = btn.getAttribute("data-copy-target");
      const codeEl = targetId ? document.getElementById(targetId) : null;
      if (!codeEl) return;
      const text = codeEl.textContent.trim();
      const old = btn.textContent;
      let copied = false;
      if (navigator.clipboard && window.isSecureContext) {
        try {
          await navigator.clipboard.writeText(text);
          copied = true;
        } catch {
          copied = false;
        }
      }
      if (!copied) {
        try {
          copied = copyTextFallback(text);
        } catch {
          copied = false;
        }
      }
      btn.textContent = copied ? "COPIÉ" : "ERREUR";
      setTimeout(() => {
        btn.textContent = old;
      }, 1600);
    });
  });
}

function setupMobileNav() {
  const toggle = document.getElementById("nav-toggle");
  const links = document.getElementById("nav-links");
  if (!toggle || !links) return;
  toggle.addEventListener("click", () => {
    links.classList.toggle("open");
  });
  links.querySelectorAll("a").forEach((a) => {
    a.addEventListener("click", () => links.classList.remove("open"));
  });
}

async function loadLatestBuildDates() {
  const base = "https://api.github.com/repos/freuja-wq/shivaos-45/actions/workflows";
  const fmtDate = (iso) => {
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return iso;
    const pad = (n) => String(n).padStart(2, "0");
    return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
  };

  try {
    const [bootcRes, isoRes] = await Promise.all([
      fetch(`${base}/build-bootc.yml/runs?status=success&per_page=1`, { cache: "no-store" }),
      fetch(`${base}/build-iso.yml/runs?status=success&per_page=1`, { cache: "no-store" }),
    ]);

    if (bootcRes.ok) {
      const data = await bootcRes.json();
      const run = data.workflow_runs && data.workflow_runs[0];
      if (run && run.updated_at) {
        const label = fmtDate(run.updated_at);
        document.querySelectorAll("[data-cfg='updatedAt']").forEach((el) => {
          el.textContent = label;
        });
      }
    }

    if (isoRes.ok) {
      const data = await isoRes.json();
      const run = data.workflow_runs && data.workflow_runs[0];
      if (run && run.updated_at) {
        const isoDateEl = document.getElementById("iso-updated-at");
        if (isoDateEl) isoDateEl.textContent = fmtDate(run.updated_at);
      }
    }
  } catch {
    // Keep static config.json values if GitHub API is unreachable
  }
}

async function loadLivePlayers() {
  const countEl = document.getElementById("live-count");
  const listEl = document.getElementById("live-players");
  if (!countEl || !listEl) return;

  try {
    const res = await fetch("./live.php", { cache: "no-store" });
    if (!res.ok) return;
    const data = await res.json();
    const players = Array.isArray(data.players) ? data.players : [];
    countEl.textContent = String(data.count || players.length);

    if (players.length === 0) {
      listEl.innerHTML =
        '<p class="hint" style="margin-top: 0">Aucun joueur actif pour le moment. Sois le premier à apparaître !</p>';
      return;
    }

    listEl.innerHTML = players
      .map((p) => {
        const twitchActions = p.twitch
          ? `<div class="live-actions">
              <button class="live-watch" type="button" data-twitch-watch="${escapeHtml(p.twitch)}">Regarder</button>
              <a class="live-twitch" href="https://www.twitch.tv/${encodeURIComponent(p.twitch)}" target="_blank" rel="noopener">Twitch</a>
            </div>`
          : "";
        return `
          <div class="live-item">
            <div class="live-main">
              <div class="live-name">${escapeHtml(p.name || "Joueur")}</div>
              <div class="live-meta">${escapeHtml(p.game || "En ligne")} · ShivaOS ${escapeHtml(p.version || "45")}</div>
            </div>
            ${twitchActions}
          </div>`;
      })
      .join("");

    listEl.querySelectorAll("[data-twitch-watch]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const channel = btn.getAttribute("data-twitch-watch");
        if (!channel) return;
        const wrap = document.getElementById("live-player-wrap");
        const frame = document.getElementById("live-player-frame");
        const label = document.getElementById("live-player-label");
        if (!wrap || !frame || !label) return;
        const host = window.location.hostname || "shivaos.com";
        frame.src = `https://player.twitch.tv/?channel=${encodeURIComponent(channel)}&parent=${encodeURIComponent(host)}&muted=true`;
        label.textContent = `LIVE · twitch.tv/${channel}`;
        wrap.hidden = false;
      });
    });
  } catch {
    // Keep default empty state when opened via file://
  }
}

function setupLivePlayerClose() {
  const closeBtn = document.getElementById("live-player-close");
  const wrap = document.getElementById("live-player-wrap");
  const frame = document.getElementById("live-player-frame");
  if (!closeBtn || !wrap || !frame) return;
  closeBtn.addEventListener("click", () => {
    frame.src = "";
    wrap.hidden = true;
  });
}

document.addEventListener("DOMContentLoaded", () => {
  loadSiteConfig();
  loadLatestBuildDates();
  loadLivePlayers();
  setupLivePlayerClose();
  setInterval(loadLivePlayers, 60000);
  setupCopyButtons();
  setupMobileNav();
});
