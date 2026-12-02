import { Controller } from '@hotwired/stimulus';

export const DESKTOP_MEDIA_QUERY = '(min-width: 769px)';

// Keeps the search fields open on desktop and collapses them behind a summary on smaller screens
const SearchSummary = class extends Controller {
  static values = { collapsible: Boolean };

  connect() {
    this.mediaQuery = window.matchMedia(DESKTOP_MEDIA_QUERY);
    this.update = this.update.bind(this);
    this.mediaQuery.addEventListener('change', this.update);
    this.update();
  }

  disconnect() {
    this.mediaQuery.removeEventListener('change', this.update);
  }

  update() {
    if (this.mediaQuery.matches) {
      this.element.open = true;
    } else if (this.collapsibleValue) {
      this.element.open = false;
    }
  }
};

export default SearchSummary;
