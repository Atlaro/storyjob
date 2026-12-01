(function () {
  const THEME_KEY = "storyjob-theme";
  const systemQuery = window.matchMedia("(prefers-color-scheme: dark)");

  function normalizePath(path) {
    if (!path || path === "/index.html") return "/";
    const clean = path.toLowerCase();
    return clean.endsWith("/") ? clean : clean + "/";
  }

  const currentPath = normalizePath(window.location.pathname);

  function markCurrent(href) {
    if (!href || href.startsWith("#")) return "";
    return normalizePath(href) === currentPath ? ' aria-current="page"' : "";
  }

  function renderHeader() {
    const headerHost = document.getElementById("site-header");
    if (!headerHost) return;

    headerHost.innerHTML = `
      <div class="scroll-progress" aria-hidden="true"></div>
      <a class="skip-link" href="#main-content">Direkt zum Inhalt springen</a>
      <header class="site-header">
        <div class="topbar">
          <a class="brand" href="/" title="StoryJob™ Startseite"${markCurrent("/")}>
            <img class="sj-brand-img" src="/assets/images/splash/branding.png" data-src-dark="/assets/images/splash/branding.png" data-src-light="/assets/images/splash/branding_dark.png" alt="StoryJob™ – Zur Startseite" decoding="async" />
          </a>

          <div class="sb" id="sb">
            <button class="sb-toggle" id="sbToggle" type="button" aria-expanded="false" aria-controls="sbMenu" aria-haspopup="true">
              Storyboard
              <span aria-hidden="true">▾</span>
            </button>

            <div class="sb-menu" id="sbMenu" role="menu" hidden>
              <a role="menuitem" href="/dna/"${markCurrent("/dna/")}>StoryJob DNA</a>
              <a role="menuitem" href="/teams/"${markCurrent("/teams/")}>StoryJob Teams</a>
              <a role="menuitem" href="/#gemeinsamkeiten">Gemeinsamkeiten</a>
              <button role="menuitem" type="button" id="sbLogin">Storyboard öffnen</button>

              <div class="sb-theme">
                <span class="sb-label">Ansicht</span>
                <div class="sb-options" role="radiogroup" aria-label="Ansicht wählen">
                  <label><input type="radio" name="theme" value="system" /> System</label>
                  <label><input type="radio" name="theme" value="dark" /> Dunkel</label>
                  <label><input type="radio" name="theme" value="light" /> Hell</label>
                </div>
              </div>
            </div>
          </div>
        </div>
      </header>
    `;
  }

  function renderFooter() {
    const footerHost = document.getElementById("site-footer");
    if (!footerHost) return;

    footerHost.innerHTML = `
      <footer class="site-footer">
        <div class="footer-inner">
          <a class="footer-brand" href="/">
            <img class="sj-brand-img" src="/assets/images/splash/branding.png" data-src-dark="/assets/images/splash/branding.png" data-src-light="/assets/images/splash/branding_dark.png" alt="StoryJob™" decoding="async" />
            <span>StoryJob™ · StoryJob DNA &amp; StoryJob Teams</span>
          </a>
          <div class="footer-links">
            <a href="/dna/"${markCurrent("/dna/")}>StoryJob DNA</a>
            <a href="/teams/"${markCurrent("/teams/")}>StoryJob Teams</a>
            <a href="/rechtliches/impressum/"${markCurrent("/rechtliches/impressum/")}>Impressum</a>
            <a href="/rechtliches/datenschutz/"${markCurrent("/rechtliches/datenschutz/")}>Datenschutz</a>
          </div>
        </div>
      </footer>
    `;
  }

  function applyTheme(theme) {
    document.documentElement.dataset.theme = theme;
    const effective = theme === "light" ? "light" : "dark";
    document.querySelectorAll("img.sj-brand-img").forEach((img) => {
      const darkSrc = img.getAttribute("data-src-dark") || "/assets/images/splash/branding.png";
      const lightSrc = img.getAttribute("data-src-light") || "/assets/images/splash/branding_dark.png";
      const targetSrc = effective === "light" ? lightSrc : darkSrc;
      if (img.getAttribute("src") !== targetSrc) {
        img.setAttribute("src", targetSrc);
      }
    });
  }

  function resolveTheme() {
    const saved = localStorage.getItem(THEME_KEY);
    if (saved === "light" || saved === "dark") return saved;
    return systemQuery.matches ? "dark" : "light";
  }

  function syncThemeControls() {
    const savedChoice = localStorage.getItem(THEME_KEY) || "system";
    document.documentElement.setAttribute("data-theme-choice", savedChoice);
    document.querySelectorAll('input[name="theme"]').forEach((radio) => {
      radio.checked = radio.value === savedChoice;
    });
    applyTheme(resolveTheme());
  }

  function handleThemeSelectChange(choice) {
    if (choice === "light" || choice === "dark") {
      localStorage.setItem(THEME_KEY, choice);
    } else {
      localStorage.removeItem(THEME_KEY);
    }
    syncThemeControls();
  }

  renderHeader();
  renderFooter();

  document.querySelectorAll('input[name="theme"]').forEach((radio) => {
    radio.addEventListener("change", () => handleThemeSelectChange(radio.value));
  });

  systemQuery.addEventListener("change", () => {
    if (!localStorage.getItem(THEME_KEY)) syncThemeControls();
  });

  syncThemeControls();

  const sb = document.getElementById("sb");
  const toggle = document.getElementById("sbToggle");
  const menu = document.getElementById("sbMenu");
  const sbLogin = document.getElementById("sbLogin");

  function setOpen(open) {
    if (!menu || !toggle) return;
    menu.hidden = !open;
    toggle.setAttribute("aria-expanded", String(open));
    if (open) menu.querySelector("a, button, input")?.focus();
  }

  toggle?.addEventListener("click", (e) => {
    e.stopPropagation();
    setOpen(menu.hidden);
  });

  sbLogin?.addEventListener("click", () => {
    setOpen(false);
    const defaultRole = currentPath.startsWith("/teams/") ? "team" : "talent";
    window.location.href = "/storyboard/?role=" + defaultRole;
  });

  document.addEventListener("click", (e) => {
    if (sb && !sb.contains(e.target)) setOpen(false);
  });

  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape" && menu && !menu.hidden) {
      setOpen(false);
      toggle?.focus();
    }
  });

  const progressBar = document.querySelector(".scroll-progress");
  window.addEventListener("scroll", () => {
    if (!progressBar) return;
    const scrollTop = window.scrollY || document.documentElement.scrollTop;
    const docHeight = document.documentElement.scrollHeight - window.innerHeight;
    const pct = docHeight > 0 ? Math.min(100, Math.max(0, (scrollTop / docHeight) * 100)) : 0;
    progressBar.style.width = pct + "%";
  }, { passive: true });
})();