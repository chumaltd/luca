# frozen_string_literal: true

require_relative 'test_helper'
require 'tmpdir'
require 'luca_support/view'

class LucaSupport::ViewTest < Minitest::Test
  include LucaSupport::View

  SAMPLE_PNG = [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53, 0xDE, 0x00, 0x00, 0x00,
    0x0C, 0x49, 0x44, 0x41, 0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
    0x00, 0x03, 0x01, 0x01, 0x00, 0x18, 0xDD, 0x8D, 0xB0, 0x00, 0x00, 0x00,
    0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82
  ].pack('C*').freeze

  def sghtmltopdf_available?
    require 'sghtmltopdf'
    true
  rescue LoadError
    false
  end

  def test_html2pdf_renders_pdf_binary
    skip 'sghtmltopdf gem is not installed' unless sghtmltopdf_available?

    pdf = html2pdf('<html><head><meta charset="utf-8"><style>@page { size: A4; }</style></head><body><h1>Invoice</h1></body></html>')
    assert_equal Encoding::ASCII_8BIT, pdf.encoding
    assert pdf.start_with?('%PDF-')
  end

  def test_save_pdf_writes_binary_file
    skip 'sghtmltopdf gem is not installed' unless sghtmltopdf_available?

    Dir.mktmpdir do |dir|
      out = File.join(dir, 'sample.pdf')
      save_pdf('<html><body><p>Hello</p></body></html>', out)
      data = File.binread(out)
      assert data.start_with?('%PDF-')
      assert data.end_with?("%%EOF\n") || data.end_with?('%%EOF')
    end
  end

  def test_erb2pdf_resolves_local_assets_in_template_dir
    skip 'sghtmltopdf gem is not installed' unless sghtmltopdf_available?

    Dir.mktmpdir do |dir|
      File.binwrite(File.join(dir, 'logo.png'), SAMPLE_PNG)
      tpl = File.join(dir, 'sample.html.erb')
      File.write(tpl, '<html><body><img src="logo.png"><img src="<%= @template_dir %>/logo.png"></body></html>')

      pdf = erb2pdf(tpl)
      assert pdf.start_with?('%PDF-')
      assert_includes pdf, '/Subtype /Image'
    end
  end
end
