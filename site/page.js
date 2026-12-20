// Baketris download page: the videos. Everything else (the download, the steps) works without this.
// - Motion allowed: the videos lose their controls, loop muted, play while on screen and pause when not;
//   the clips below load only when they come near.
// - Reduced motion (or Data Saver): nothing plays by itself; the posters show, with controls.
// - The hero's sound button swaps in the version with the game's sound, at the same moment.
(function () {
  "use strict";
  var still = window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches;
  var save = navigator.connection && navigator.connection.saveData;
  var auto = !still && !save;
  var vids = Array.prototype.slice.call(document.querySelectorAll("video.v"));
  var hero = document.getElementById("hero");
  var btn = document.getElementById("unmute");
  var sound = false;

  function play(v) {
    var p = v.play();
    // refused (a browser that blocks even muted autoplay): the controls come back to play it by hand.
    // (An AbortError is only a play() cut short by load(), as the sound swap does: not a refusal.)
    if (p && p.catch) p.catch(function (e) { if (e && e.name === "NotAllowedError") v.controls = true; });
  }

  if (auto) {
    vids.forEach(function (v) {
      v.controls = false;
      v.muted = true;
      v.setAttribute("muted", "");
    });
  }

  if ("IntersectionObserver" in window) {
    var io = new IntersectionObserver(function (es) {
      es.forEach(function (e) {
        var v = e.target;
        if (e.isIntersecting) {
          if (auto || (v === hero && sound)) play(v);
        } else if (!v.paused) {
          v.pause();
        }
      });
    }, { rootMargin: "120px 0px", threshold: 0.15 });
    vids.forEach(function (v) { io.observe(v); });
  } else if (auto) {
    vids.forEach(function (v) { v.preload = "auto"; play(v); });
  }

  if (!hero || !btn) return;
  btn.hidden = false;
  var label = btn.querySelector(".lb");

  function swapToSound() {
    var t = hero.currentTime || 0;
    var srcs = hero.querySelectorAll("source");
    srcs[0].src = hero.getAttribute("data-sound-mp4");
    srcs[1].src = hero.getAttribute("data-sound-webm");
    hero.load();
    hero.addEventListener("loadedmetadata", function once() {
      hero.removeEventListener("loadedmetadata", once);
      try { hero.currentTime = t; } catch (e) {}
    });
    hero.setAttribute("data-swapped", "1");
  }

  btn.addEventListener("click", function () {
    sound = !sound;
    if (sound && !hero.hasAttribute("data-swapped")) swapToSound();
    hero.muted = !sound;
    btn.setAttribute("aria-pressed", sound ? "true" : "false");
    label.textContent = sound ? "Sound on · tap to mute" : "Tap for sound";
    if (sound || auto) play(hero);
  });
})();
