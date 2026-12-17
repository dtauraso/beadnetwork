function fitAll() {
  document.querySelectorAll(".fit").forEach(f => {
    const dev = f.firstElementChild;
    const avail = f.parentElement.clientWidth - (f.dataset.side ? 320 : 0);
    const natural = dev.offsetWidth;
    f.style.zoom = Math.min(1, Math.max(0.35, avail / natural));
  });
}

document.querySelectorAll("[data-frame]").forEach(el => {
  el.innerHTML = FRAMES[el.dataset.frame]();
});
window.addEventListener("resize", fitAll);
fitAll();
