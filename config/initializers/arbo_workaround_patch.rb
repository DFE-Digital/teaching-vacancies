module RailsCaptureRestore
  def capture(*, **, &)
    value = nil
    @output_buffer ||= ActionView::OutputBuffer.new
    buffer = @output_buffer.capture { value = yield(*, **) }
    return value.render_in if buffer.blank? && value.is_a?(Arbo::Element)

    string = @output_buffer.equal?(value) ? buffer : (buffer.presence || value)
    case string
    when ActionView::OutputBuffer then string.to_s
    when ActiveSupport::SafeBuffer then string
    when String then ERB::Util.html_escape(string)
    end
  end
end
ActiveSupport.on_load(:action_view) { prepend RailsCaptureRestore }
