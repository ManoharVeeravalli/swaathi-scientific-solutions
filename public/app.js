/* ==========================================================================
   Swaathi Scientific Solutions — Interactive Filters, Navigation & Contact Form
   ========================================================================== */

(function () {
  "use strict";

  // 1. Mobile Navigation Toggle
  const mobileMenuBtn = document.getElementById("mobileMenuBtn");
  const mobileNav = document.getElementById("mobileNav");

  if (mobileMenuBtn && mobileNav) {
    mobileMenuBtn.addEventListener("click", () => {
      const isExpanded = mobileMenuBtn.getAttribute("aria-expanded") === "true";
      mobileMenuBtn.setAttribute("aria-expanded", String(!isExpanded));
      mobileNav.classList.toggle("is-open", !isExpanded);
    });

    mobileNav.querySelectorAll("a").forEach((link) => {
      link.addEventListener("click", () => {
        mobileMenuBtn.setAttribute("aria-expanded", "false");
        mobileNav.classList.remove("is-open");
      });
    });
  }

  // 2. Product Profile Category & Search Filtering
  const filterButtons = document.querySelectorAll(".filter-pill");
  const searchInput = document.getElementById("profileSearchInput");
  const cards = document.querySelectorAll("#profileGrid .profile-card");
  const emptyState = document.getElementById("profileEmpty");
  const resetBtn = document.getElementById("profileResetBtn");

  if (cards.length) {
    let activeFilter = "all";
    let searchQuery = "";

    const applyFilters = () => {
      const q = searchQuery.trim().toLowerCase();
      let visibleCount = 0;

      cards.forEach((card) => {
        const category = card.dataset.category || "";
        const matchesCategory = activeFilter === "all" || category === activeFilter;
        const matchesQuery = !q || card.textContent.toLowerCase().includes(q);
        const isVisible = matchesCategory && matchesQuery;

        card.hidden = !isVisible;
        if (isVisible) visibleCount += 1;
      });

      if (emptyState) {
        emptyState.hidden = visibleCount > 0;
      }
    };

    filterButtons.forEach((btn) => {
      btn.addEventListener("click", () => {
        activeFilter = btn.dataset.filter || "all";
        filterButtons.forEach((b) => b.classList.remove("is-active"));
        btn.classList.add("is-active");
        applyFilters();
      });
    });

    if (searchInput) {
      searchInput.addEventListener("input", (e) => {
        searchQuery = e.target.value;
        applyFilters();
      });
    }

    if (resetBtn) {
      resetBtn.addEventListener("click", () => {
        activeFilter = "all";
        searchQuery = "";
        if (searchInput) searchInput.value = "";
        filterButtons.forEach((b) =>
          b.classList.toggle("is-active", b.dataset.filter === "all")
        );
        applyFilters();
      });
    }
  }

  // 3. Contact Us Form Validation (Static Demo Handler)
  const contactForm = document.getElementById("contactForm");
  const contactFeedback = document.getElementById("contactFeedback");

  if (contactForm && contactFeedback) {
    contactForm.addEventListener("submit", (e) => {
      e.preventDefault();
      contactFeedback.className = "form-feedback";
      contactFeedback.textContent = "";

      const name = contactForm.contactName.value.trim();
      const org = contactForm.contactOrg.value.trim();
      const email = contactForm.contactEmail.value.trim();
      const office = contactForm.contactOffice.value;
      const topic = contactForm.contactTopic.value;
      const message = contactForm.contactMessage.value.trim();

      const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

      if (!name || !org || !emailRegex.test(email) || message.length < 8) {
        contactFeedback.className = "form-feedback is-error";
        contactFeedback.textContent =
          "Please enter your name, institution/company, a valid email address, and a brief message.";
        return;
      }

      const refId = `SSS-${Math.floor(100000 + Math.random() * 900000)}`;
      contactFeedback.className = "form-feedback is-success";
      contactFeedback.textContent = `Reference ${refId}: Thank you, ${name} (${org}). Your ${topic} message for ${office} has been recorded.`;
      contactForm.reset();
    });
  }

  // 4. Footer Year
  const yearEl = document.getElementById("currentYear");
  if (yearEl) {
    yearEl.textContent = String(new Date().getFullYear());
  }
})();
