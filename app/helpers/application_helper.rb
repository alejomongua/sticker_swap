module ApplicationHelper
  def qr_code_svg(text, module_size: 4)
    return if text.blank?

    qrcode = RQRCode::QRCode.new(text)

    qrcode.as_svg(
      border_modules: 1,
      color: "111827",
      module_size: module_size,
      offset: 0,
      shape_rendering: "crispEdges",
      standalone: true,
      use_path: true
    ).html_safe
  end
end
