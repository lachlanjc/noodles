class BaseSerializer
  include Rails.application.routes.url_helpers

  attr_reader :object

  def initialize(object)
    @object = object
  end

  def self.attributes(*names)
    @attribute_names ||= []
    @attribute_names.concat(names.map(&:to_sym))
  end

  def self.attribute_names
    @attribute_names || []
  end

  def self.cache_key_prefix(key = nil)
    @cache_key_prefix = key if key
    @cache_key_prefix
  end

  def self.serialize(object)
    new(object).as_json
  end

  def self.serialize_collection(collection)
    collection.map { |item| new(item).as_json }
  end

  def as_json(_options = nil)
    prefix = self.class.cache_key_prefix
    if prefix && object.respond_to?(:cache_key_with_version)
      Rails.cache.fetch([prefix, object.cache_key_with_version]) { build_attributes }
    else
      build_attributes
    end
  end

  private

  def build_attributes
    self.class.attribute_names.each_with_object({}) do |attr, hash|
      hash[attr] = respond_to?(attr) ? public_send(attr) : object.public_send(attr)
    end
  end
end
