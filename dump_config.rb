MAX_LEN = 100

def truncate(str)
  s = str.to_s.gsub(/:0x[0-9a-f]+/, '')
  s.length > MAX_LEN ? "#{s[0, MAX_LEN]} ..." : s
end

def flatten(val, prefix = "", depth = 0)
  return [[prefix, "<<too_deep>>"]] if depth > 4

  case val
  when NilClass, TrueClass, FalseClass, Integer, Float, String, Symbol
    [[prefix, truncate(val.inspect)]]
  when Array
    return [[prefix, "[]"]] if val.empty?
    val.each_with_index.flat_map { |v, i| flatten(v, "#{prefix}[#{i}]", depth + 1) }
  when Hash
    return [[prefix, "{}"]] if val.empty?
    val.flat_map { |k, v| flatten(v, "#{prefix}.#{k}", depth + 1) }
  when Proc, Method, UnboundMethod
    [[prefix, "<<Proc>>"]]
  else
    # Logger・CacheStore・PathオブジェクトはRailsバージョン間で変わらない内部実装のため文字列で表現
    name = val.class.name.to_s
    is_impl_object = name.match?(/Logger|::Cache::[^S]|::Paths::Path\z|Monitor\z|\AFile\z|\AIO\z|IPAddr|Encoding|ActiveSupport::Duration/)
    if !is_impl_object && val.respond_to?(:instance_variables) && val.instance_variables.any?
      val.instance_variables.sort.flat_map do |ivar|
        child_key = "#{prefix}.#{ivar.to_s.delete_prefix('@')}"
        begin
          flatten(val.instance_variable_get(ivar), child_key, depth + 1)
        rescue => e
          [[child_key, "<<error: #{e.message}>>"]]
        end
      end
    else
      [[prefix, truncate(val.inspect)]]
    end
  end
end

# paths は Rails 内部のファイルシステム定義、middleware は __middleware__ で別途出力するため除外
SKIP_KEYS = %w[paths middleware].to_set

rows = []

Rails.application.config.instance_variables.sort.each do |var|
  key = var.to_s.delete_prefix("@")
  next if SKIP_KEYS.include?(key)
  begin
    rows += flatten(Rails.application.config.instance_variable_get(var), key)
  rescue => e
    rows << [key, "<<error: #{e.message}>>"]
  end
end

%w[
  active_record action_controller action_dispatch
  active_support active_job action_mailer
  active_storage i18n
  action_view active_model action_cable
  action_text action_mailbox
  solid_queue solid_cache solid_cable
].each do |name|
  obj = Rails.application.config.send(name)
  rows += flatten(obj, name)
rescue NoMethodError
  next
rescue => e
  rows << [name, "<<error: #{e.message}>>"]
end

# config オブジェクト（OrderedOptions）に入らないクラス属性のデフォルト値
# NoMethodError は該当バージョンに存在しない属性なのでスキップ
[
  ["active_record.action_on_strict_loading_violation", -> { ActiveRecord::Base.action_on_strict_loading_violation }],
  ["active_record.destroy_association_async_job",      -> { ActiveRecord::Base.destroy_association_async_job }],
  ["active_record.strict_loading_by_default",          -> { ActiveRecord::Base.strict_loading_by_default }],
  ["active_job.default_queue_name",                    -> { ActiveJob::Base.default_queue_name }],
  ["active_job.log_arguments",                         -> { ActiveJob::Base.log_arguments }],
  ["active_job.queue_name_delimiter",                  -> { ActiveJob::Base.queue_name_delimiter }],
  ["active_job.queue_name_prefix",                     -> { ActiveJob::Base.queue_name_prefix }],
  ["active_storage.binary_content_type",                       -> { ActiveStorage.binary_content_type }],
  ["active_storage.draw_routes",                             -> { ActiveStorage.draw_routes }],
  ["active_storage.unsupported_image_processing_arguments",  -> { ActiveStorage.unsupported_image_processing_arguments }],
  ["active_storage.queues.mirror",                     -> { ActiveStorage.queues.mirror }],
  ["active_storage.resolve_model_to_route",            -> { ActiveStorage.resolve_model_to_route }],
  ["active_storage.routes_prefix",                     -> { ActiveStorage.routes_prefix }],
  ["active_storage.service_urls_expire_in",            -> { ActiveStorage.service_urls_expire_in }],
  ["active_storage.variant_processor",                 -> { ActiveStorage.variant_processor }],
  ["active_storage.video_preview_arguments",           -> { ActiveStorage.video_preview_arguments }],
  ["action_controller.action_on_unpermitted_parameters", -> { ActionController::Parameters.action_on_unpermitted_parameters }],
  ["action_controller.always_permitted_parameters",      -> { ActionController::Parameters.always_permitted_parameters }],
  ["action_controller.permit_all_parameters",            -> { ActionController::Parameters.permit_all_parameters }],
  ["action_mailer.delivery_job", -> { ActionMailer::Base.delivery_job }],
  ["colorize_logging", -> { Rails.application.config.colorize_logging }],
  ["log_tags",         -> { Rails.application.config.log_tags }],
  ["active_support.cache_format_version",              -> { Rails.application.config.active_support.cache_format_version }],
  ["active_support.utc_to_local_returns_utc_offset_times", -> { DateAndTime::Compatibility.utc_to_local_returns_utc_offset_times }],
  ["regexp.timeout",   -> { Regexp.timeout }],
].each do |key, fn|
  begin
    rows += flatten(fn.call, key)
  rescue NoMethodError
    next
  rescue => e
    rows << [key, "<<error: #{e.message}>>"]
  end
end

Rails.application.middleware.each_with_index do |m, i|
  rows << ["__middleware__[#{i}]", truncate(m.inspect)]
end

rows.sort_by { |k, _| k }.each { |k, v| puts "#{k}\t#{v}" }
