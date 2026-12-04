/**
 * @jest-environment jsdom
 */

import { Application } from '@hotwired/stimulus';
import SearchSummaryController from './searchSummary';

const mockMediaQuery = (matches) => {
  const listeners = [];
  const mediaQuery = {
    matches,
    addEventListener: (_event, listener) => listeners.push(listener),
    removeEventListener: jest.fn(),
    change: (newMatches) => {
      mediaQuery.matches = newMatches;
      listeners.forEach((listener) => listener());
    },
  };
  window.matchMedia = jest.fn(() => mediaQuery);
  return mediaQuery;
};

const render = async (collapsible) => {
  document.body.innerHTML = `<details open data-controller="search-summary" data-search-summary-collapsible-value="${collapsible}">
    <summary>maths</summary><div>fields</div>
  </details>`;
  await new Promise((resolve) => { setTimeout(resolve, 0); });
  return document.querySelector('details');
};

describe('searchSummary', () => {
  let application;

  beforeEach(() => {
    application = Application.start();
    application.register('search-summary', SearchSummaryController);
  });

  afterEach(() => {
    application.stop();
  });

  test('collapses on small screens when there is a search to summarise', async () => {
    mockMediaQuery(false);
    const details = await render(true);
    expect(details.open).toBe(false);
  });

  test('stays open on small screens when there is no search to summarise', async () => {
    mockMediaQuery(false);
    const details = await render(false);
    expect(details.open).toBe(true);
  });

  test('stays open on desktop and reopens when the screen widens', async () => {
    const mediaQuery = mockMediaQuery(true);
    const details = await render(true);
    expect(details.open).toBe(true);

    mediaQuery.change(false);
    expect(details.open).toBe(false);

    mediaQuery.change(true);
    expect(details.open).toBe(true);
  });

  test('stops listening when disconnected', async () => {
    const mediaQuery = mockMediaQuery(true);
    await render(true);
    document.body.innerHTML = '';
    await new Promise((resolve) => { setTimeout(resolve, 0); });
    expect(mediaQuery.removeEventListener).toHaveBeenCalled();
  });
});
