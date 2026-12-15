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

const menu = document.querySelector(".cv-toc");

// pinned heads sit right under the sticky menu; its height depends on fonts and zoom, so measure it.
if (menu) {
  const setPinTop = () => {
    document.documentElement.style.setProperty("--pin-top", `${menu.getBoundingClientRect().height}px`);
  };
  setPinTop();
  window.addEventListener("resize", setPinTop);
  if (document.fonts) document.fonts.ready.then(setPinTop);
}
const items = menu
  ? [...menu.querySelectorAll("a[href^='#']")]
      .map((link) => ({ id: link.getAttribute("href").slice(1), link }))
      .map((item) => ({ ...item, section: document.getElementById(item.id) }))
      .filter((item) => item.section)
  : [];

if (items.length > 0) {
  // a clicked item stays current until the visitor scrolls away from where its jump landed,
  // so a short section at the end of the page is not overridden by the one above it.
  let pinned = null;
  let current;
  let frame = null;

  function scrollPadding() {
    return parseFloat(getComputedStyle(document.documentElement).scrollPaddingTop) || 0;
  }

  function findCurrent() {
    if (pinned) {
      if (Math.abs(window.scrollY - pinned.y) < 4) return pinned.id;
      pinned = null;
    }
    const root = document.documentElement;
    if (window.scrollY > 0 && window.scrollY + window.innerHeight >= root.scrollHeight - 2) {
      return items[items.length - 1].id;
    }
    // the current section is the last one whose top has crossed a line a third of the way down,
    // and never above where a menu jump puts a section's top.
    const line = Math.max(scrollPadding() + 8, window.innerHeight / 3);
    let found = null;
    for (const item of items) {
      if (item.section.getBoundingClientRect().top <= line) found = item.id;
    }
    return found;
  }

  function revealInMenu(link) {
    // scroll only the menu sideways; scrollIntoView would also move the page under a sticky menu.
    const box = menu.getBoundingClientRect();
    const rect = link.getBoundingClientRect();
    if (rect.left < box.left) menu.scrollLeft += rect.left - box.left - 16;
    else if (rect.right > box.right) menu.scrollLeft += rect.right - box.right + 16;
  }

  function update() {
    frame = null;
    const next = findCurrent();
    if (next === current) return;
    current = next;
    // above the first section nothing is current, so show the menu from its start.
    if (current === null) menu.scrollLeft = 0;
    items.forEach(({ id, link }) => {
      const isCurrent = id === current;
      link.classList.toggle("is-current", isCurrent);
      if (isCurrent) {
        link.setAttribute("aria-current", "location");
        revealInMenu(link);
      } else {
        link.removeAttribute("aria-current");
      }
    });
  }

  function schedule() {
    if (frame === null) frame = requestAnimationFrame(update);
  }

  function pin(id) {
    // the jump happens after the click and the hash change, so read where it landed a frame later.
    requestAnimationFrame(() => {
      pinned = { id, y: window.scrollY };
      schedule();
    });
  }

  items.forEach(({ id, link }) => link.addEventListener("click", () => pin(id)));
  window.addEventListener("hashchange", () => {
    const id = decodeURIComponent(location.hash.slice(1));
    if (items.some((item) => item.id === id)) pin(id);
  });
  window.addEventListener("scroll", schedule, { passive: true });
  window.addEventListener("resize", schedule);

  const start = decodeURIComponent(location.hash.slice(1));
  if (items.some((item) => item.id === start)) pin(start);
  else schedule();
}
