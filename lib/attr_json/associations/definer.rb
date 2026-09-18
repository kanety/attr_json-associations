# frozen_string_literal: true

require_relative 'association/belongs_to'
require_relative 'association/has_many'
require_relative 'association/has_one'
require_relative 'loader/belongs_to'
require_relative 'loader/has_many'
require_relative 'loader/has_one'

module AttrJson::Associations
  class Definer
    def initialize(type, klass, args, options)
      @type = type
      @klass = klass
      @assoc = Association.const_get(@type.to_s.classify).new(klass, args, options)
    end

    def call
      @klass.attr_json_associations = @klass.attr_json_associations.merge(@assoc.name => @assoc)
      generated_association_methods.class_eval <<-RUBY, __FILE__, __LINE__ + 1
        def #{@assoc.name}
          assoc = self.class.attr_json_associations[:#{@assoc.name}]
          @attr_json_associations_cache[:#{@assoc.name}] ||=
            AttrJson::Associations::Loader::#{@type.to_s.classify}.new(assoc, self).call
        end
      RUBY

      if @assoc.is_a?(AttrJson::Associations::Association::BelongsTo)
        generated_association_methods.class_eval <<-RUBY, __FILE__, __LINE__ + 1
          def #{@assoc.foreign_key}=(val)
            super.tap do
              @attr_json_associations_cache[:#{@assoc.name}] = nil
            end
          end
        RUBY
      end
    end

    private

    def generated_association_methods
      if @klass.const_defined?(:AttrJsonAssociationsMethods, false)
        @klass.const_get(:AttrJsonAssociationsMethods, false)
      else
        @klass.const_set(:AttrJsonAssociationsMethods, Module.new).tap do |mod|
          @klass.prepend mod
        end
      end
    end
  end
end
