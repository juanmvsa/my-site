// cv pages: remember a language switch for the homepage, and mark the section in view in the menu.

// the homepage reads localStorage "language", so switching here carries over when the visitor goes back.
document.querySelectorAll("[data-set-language]").forEach((link) => {
  link.addEventListener("click", () => {
    try {
      localStorage.setItem("language", link.dataset.setLanguage);
    } catch (error) {
      // storage can be blocked; the link still works.
    }
  });
});

const menuLinks = new Map();
document.querySelectorAll(".cv-toc a[href^='#']").forEach((link) => {
  menuLinks.set(link.getAttribute("href").slice(1), link);
});

if (menuLinks.size > 0 && "IntersectionObserver" in window) {
  const visible = new Set();

  function markCurrent() {
    // the first section, in document order, that is on screen is the current one.
    const current = [...menuLinks.keys()].find((id) => visible.has(id));
    menuLinks.forEach((link, id) => {
      const isCurrent = id === current;
      link.classList.toggle("is-current", isCurrent);
      if (isCurrent) {
        link.setAttribute("aria-current", "location");
        // keep the highlighted item in view in the sideways-scrolling menu on phones.
        link.scrollIntoView({ block: "nearest", inline: "nearest" });
      } else {
        link.removeAttribute("aria-current");
      }
    });
  }

  const observer = new IntersectionObserver((entries) => {
    entries.forEach((entry) => {
      if (entry.isIntersecting) visible.add(entry.target.id);
      else visible.delete(entry.target.id);
    });
    markCurrent();
  }, { rootMargin: "-56px 0px -55% 0px" });

  menuLinks.forEach((_, id) => {
    const section = document.getElementById(id);
    if (section) observer.observe(section);
  });
}
