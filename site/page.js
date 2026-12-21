// Baketris download page: the main button for the visitor's own system, and the videos. Everything else (the
// downloads, the steps) works without this; without it the main button is Android's.
(function () {
  "use strict";
  var ua = navigator.userAgent || "";
  var pf = (navigator.userAgentData && navigator.userAgentData.platform) || navigator.platform || "";
  var os = /android/i.test(ua + " " + pf) || /arm|aarch/i.test(pf) ? "android"   // (a phone asking for the desktop site too)
    : /iphone|ipad|ipod/i.test(ua) || (/mac/i.test(pf) && navigator.maxTouchPoints > 1) ? "ios"
    : /cros/i.test(ua) ? ""
    : /^win/i.test(pf) || /windows/i.test(ua) ? "windows"
    : /mac/i.test(pf) || /mac os x/i.test(ua) ? "mac"
    : /linux|x11/i.test(pf) || /linux|x11/i.test(ua) ? "linux"
    : "";
  if (!os) return;
  var all = document.querySelectorAll(".plat");
  var mine = null;
  for (var i = 0; i < all.length; i++) if (all[i].getAttribute("data-os") === os) mine = all[i];
  if (!mine) return;
  mine.classList.add("yours");
  var mains = document.querySelectorAll(".dl-main");
  if (os === "ios") {                                     // nothing to download: playing in Safari is the main button
    document.querySelector(".top .dl-main").hidden = true;
    document.querySelector(".ios-note").hidden = false;
    document.querySelector(".top .dl-play").hidden = false;
    document.querySelector(".top .play").hidden = true;
    var again = document.querySelector(".again .dl-main");
    again.href = "./play/";
    again.removeAttribute("download");
    again.querySelector(".dl-big").textContent = "Play now";
    again.querySelector(".dl-small").textContent = "in Safari · nothing to install";
    document.querySelector(".others").hidden = true;
    document.querySelector(".dl-how").hidden = true;
    return;
  }
  var link = mine.querySelector("a.plat-dl");
  for (var k = 0; k < mains.length; k++) {
    mains[k].href = link.getAttribute("href");
    mains[k].querySelector(".dl-small").innerHTML = mine.getAttribute("data-for");
  }
  document.querySelector(".dl-how").href = mine.getAttribute("data-how");
  if (os !== "android") {
    var o = document.querySelector(".others");
    o.innerHTML = 'Also for <a href="#get">Android, ' + (os === "windows" ? "Mac" : "Windows") + ", " +
      (os === "linux" ? "Mac" : "Linux") + " and the Steam&nbsp;Deck</a>.";
  }
})();

// The videos.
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
