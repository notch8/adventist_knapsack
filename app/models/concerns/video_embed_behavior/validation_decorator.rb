# frozen_string_literal: true

# OVERRIDE Hyku v6.2.0 VideoEmbedBehavior::Validation: require video_embed to be a
# whole YouTube embed or Vimeo player URL, not just contain one. Remove once Hyku
# anchors this pattern upstream.
module VideoEmbedBehavior
  module ValidationDecorator
    # Also matches values Hyku's own check rejects, so those get one error, not two.
    WHOLE_EMBED_URL = %r{\A(?:https?://(www\.)?(player\.vimeo\.com|youtube\.com/embed)/\S*\z|
                         (?!.*https?://(www\.)?(player\.vimeo\.com|youtube\.com/embed)))}mx

    # Marks a class that has the check; subclasses inherit both.
    module Registered; end

    # Hyku adds its check in an `included` block, so add this one next to it on
    # every class that includes the module.
    module Registration
      def append_features(base)
        return false unless super

        ValidationDecorator.register(base)
        true
      end
    end

    def self.register(base)
      return if base.is_a?(Registered)

      base.extend(Registered)
      base.validates :video_embed,
                     allow_blank: true,
                     format: {
                       with: WHOLE_EMBED_URL,
                       message: lambda { |_object, _data|
                         I18n.t('errors.messages.valid_embed_url',
                                default: 'must be a valid YouTube or Vimeo Embed URL.')
                       }
                     },
                     if: :responds_to_video_embed?
    end
  end
end

VideoEmbedBehavior::Validation.singleton_class.prepend(VideoEmbedBehavior::ValidationDecorator::Registration)

# Classes loaded before this decorator already ran Hyku's included block. Parents
# first, so a subclass inherits the check rather than getting a second copy.
ObjectSpace.each_object(Class)
           .select { |klass| klass < VideoEmbedBehavior::Validation }
           .sort_by { |klass| klass.ancestors.size }
           .each { |klass| VideoEmbedBehavior::ValidationDecorator.register(klass) }
