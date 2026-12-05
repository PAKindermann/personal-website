/* Tabs and folding abstracts */
(function () {
  "use strict";

  var each = function (list, fn) { Array.prototype.forEach.call(list, fn); };

  /* ---------- Tabs ---------- */

  var nav = document.querySelector("nav.tabs");
  var tabs = [];
  var panels = [];

  if (nav) {
    each(nav.querySelectorAll('a[href^="#"]'), function (link) {
      var panel = document.getElementById(link.getAttribute("href").slice(1));
      if (!panel || !panel.classList.contains("tab-panel")) return;
      tabs.push(link);
      panels.push(panel);
    });
  }

  function activate(index, moveFocus) {
    tabs.forEach(function (tab, i) {
      var selected = i === index;
      tab.setAttribute("aria-selected", selected ? "true" : "false");
      tab.tabIndex = selected ? 0 : -1;
      panels[i].hidden = !selected;
    });
    if (moveFocus) tabs[index].focus();
  }

  function select(index, moveFocus) {
    activate(index, moveFocus);
    if (window.history && history.replaceState) {
      history.replaceState(null, "", "#" + panels[index].id);
    }
  }

  if (tabs.length) {
    nav.setAttribute("role", "tablist");
    tabs.forEach(function (tab, i) {
      var panel = panels[i];
      tab.id = tab.id || "tab-" + panel.id;
      tab.setAttribute("role", "tab");
      tab.setAttribute("aria-controls", panel.id);
      panel.setAttribute("role", "tabpanel");
      panel.setAttribute("aria-labelledby", tab.id);
      panel.classList.add("tab-panel");

      tab.addEventListener("click", function (event) {
        event.preventDefault();
        select(i, false);
      });

      tab.addEventListener("keydown", function (event) {
        var next = null;
        if (event.key === "ArrowRight") next = (i + 1) % tabs.length;
        else if (event.key === "ArrowLeft") next = (i - 1 + tabs.length) % tabs.length;
        else if (event.key === "Home") next = 0;
        else if (event.key === "End") next = tabs.length - 1;
        else if (event.key === " " || event.key === "Spacebar") next = i;
        if (next === null) return;
        event.preventDefault();
        select(next, true);
      });
    });
    document.documentElement.classList.add("tabs-ready");
  }

  /* ---------- Folding abstracts ---------- */

  var buttons = document.querySelectorAll(".abstract-toggle");

  function setOpen(button, open) {
    var abstract = document.getElementById(button.getAttribute("aria-controls"));
    if (!abstract) return;
    button.setAttribute("aria-expanded", open ? "true" : "false");
    abstract.classList.toggle("is-open", open);
  }

  each(buttons, function (button) {
    button.addEventListener("click", function () {
      setOpen(button, button.getAttribute("aria-expanded") !== "true");
    });
  });

  /* ---------- URL hash ---------- */

  function followAddress(scroll) {
    var id = decodeURIComponent(window.location.hash.slice(1));
    var target = id ? document.getElementById(id) : null;

    if (tabs.length) {
      var index = 0;
      panels.forEach(function (panel, i) {
        if (target && panel.contains(target)) index = i;
      });
      activate(index, false);
    }

    if (!target) return;
    var abstractId = id.indexOf("abstract-") === 0 ? id : "abstract-" + id;
    each(buttons, function (button) {
      if (button.getAttribute("aria-controls") === abstractId) setOpen(button, true);
    });
    // scroll once the panel is visible
    if (scroll && panels.indexOf(target) === -1) target.scrollIntoView();
  }

  followAddress(false);
  window.addEventListener("hashchange", function () { followAddress(true); });
})();
