# frozen_string_literal: true
require 'luca_record'
require 'pathname'

class LucaCmd
  # Warn and fall back to UTF-8 when Ruby defaults to US-ASCII due to a missing
  # or non-UTF-8 locale.
  #
  def self.ensure_utf8_encoding
    return unless Encoding.default_external == Encoding::US_ASCII

    locale_vars = %w[LC_ALL LC_CTYPE LANG].filter_map do |key|
      val = ENV[key]
      "#{key}=#{val}" if val && !val.empty?
    end
    detail = ["locale charmap: #{Encoding.locale_charmap}", *locale_vars].join(', ')
    warn "WARN: Encoding.default_external is US-ASCII (#{detail}); falling back to UTF-8. Set a UTF-8 locale such as LANG=C.UTF-8."
    Encoding.default_external = Encoding::UTF_8
  end

  # Search app specific dir from pwd either in direct or monorepo configuration.
  # 'config/' subdir has priority for consolidating shared config between apps.
  #
  def self.check_dir(essential_dir, ext_conf: nil)
    ensure_utf8_encoding
    if Dir.exist?('config')
      LucaRecord::CONST.set_configdir(Pathname(Dir.pwd) / 'config')
    end
    unless Dir.exist?('data')
      Dir.glob('*').reject { |f| File.symlink?(f) }
        .find { |f| File.directory?("#{f}/data/#{essential_dir}") }.tap do |d|
        abort "No valid data directory, exit..." if d.nil?

        Dir.chdir(d)
        if Dir.exist?('config')
          LucaRecord::CONST.set_configdir(Pathname(Dir.pwd) / 'config')
        end
      end
    end
    LucaRecord::Base.load_project(Dir.pwd, ext_conf: ext_conf)
    yield
  end
end
