function fitAll() {
  document.querySelectorAll(".fit").forEach(f => {
    const dev = f.firstElementChild;
    const avail = f.parentElement.clientWidth - (f.dataset.side ? 320 : 0);
    const natural = dev.offsetWidth;
    const max = Number(f.dataset.max || 1);
    f.style.zoom = Math.min(max, Math.max(0.35, avail / natural));
  });
}

document.querySelectorAll("[data-frame]").forEach(el => {
  el.innerHTML = FRAMES[el.dataset.frame]();
});
window.addEventListener("resize", fitAll);
fitAll();
