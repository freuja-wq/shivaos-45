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
        isoBtn.textContent = `Télécharger ShivaOS ${cfg.version} ISO`;
        isoBtn.removeAttribute("aria-disabled");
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

document.addEventListener("DOMContentLoaded", () => {
  loadSiteConfig();
  setupCopyButtons();
  setupMobileNav();
});
