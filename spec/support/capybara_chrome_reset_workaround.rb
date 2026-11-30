require "capybara/selenium/driver"

# Chrome 158 rejects the "*" origin that Capybara 3.40.0 passes to Storage.clearDataForOrigin
# when it resets the session, so every Selenium-driven (a11y) spec fails after it runs.
# This mirrors the proposed upstream fix: clear all cookies and the local storage of the page
# being reset instead.
#
# https://github.com/teamcapybara/capybara/issues/2865
# https://github.com/teamcapybara/capybara/pull/2868
#
# Delete this file once a Capybara release includes that fix.
module CapybaraChromeResetWorkaround
  def reset!
    origin = origin_before_reset
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError => e
    raise unless e.message.include?("is not a valid URL")

    execute_cdp("Network.clearBrowserCookies")
    execute_cdp("Storage.clearDataForOrigin", origin: origin, storageTypes: "local_storage") if origin && clear_all_storage?
  end

  private

  def origin_before_reset
    return unless @browser

    # Capybara's reset! keeps the first window and closes the rest, so read that window's URL
    switch_to_window(window_handles.first)
    origin = Addressable::URI.parse(current_url)&.origin
    origin if origin&.start_with?("http")
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetWorkaround)
