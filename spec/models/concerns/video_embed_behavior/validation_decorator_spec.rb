# frozen_string_literal: true

require 'rails_helper'

RSpec.describe VideoEmbedBehavior::ValidationDecorator do
  subject(:record) { klass.new(video_embed: url) }

  let(:klass) do
    Class.new do
      include ActiveModel::Model
      include ActiveModel::Validations
      include VideoEmbedBehavior::Validation
      attr_accessor :video_embed

      def self.name
        'VideoEmbedTestRecord'
      end
    end
  end

  [
    'https://www.youtube.com/embed/Znf73dsFdC8',
    'https://youtube.com/embed/Znf73dsFdC8?si=abc',
    'http://www.youtube.com/embed/Znf73dsFdC8',
    'https://player.vimeo.com/video/467705700?h=abc'
  ].each do |valid_url|
    context "with #{valid_url}" do
      let(:url) { valid_url }

      it { is_expected.to be_valid }
    end
  end

  [ConferenceItemResourceForm, DatasetResourceForm, ExamPaperResourceForm, JournalArticleResourceForm, PublishedWorkResourceForm, ThesisResourceForm].each do |form_class|
    it "adds the whole URL check to #{form_class}" do
      expect(form_class).to be_a(described_class::Registered)
    end
  end

  describe 'on a work form' do
    subject(:form) { GenericWorkResourceForm.for(GenericWorkResource.new) }

    let(:default_admin_set) { instance_double(AdminSetResource, title: 'DEFAULT_ADMINSET', id: 'DEFAULT_ADMINSET_ID') }

    before { allow(Hyrax::AdminSetCreateService).to receive(:find_or_create_default_admin_set).and_return(default_admin_set) }

    it 'rejects a URL that only contains an embed URL' do
      form.validate(video_embed: 'https://example.com/?x=1&https://www.youtube.com/embed')
      expect(form.errors[:video_embed].size).to eq 1
    end

    it 'accepts a YouTube embed URL' do
      form.validate(video_embed: 'https://www.youtube.com/embed/Znf73dsFdC8')
      expect(form.errors[:video_embed]).to be_empty
    end
  end

  context 'when the value fails both checks' do
    let(:url) { 'not a url' }

    it 'reports the error once' do
      record.valid?
      expect(record.errors[:video_embed].size).to eq 1
    end
  end

  context 'when blank' do
    let(:url) { '' }

    it { is_expected.to be_valid }
  end

  [
    'https://w.soundcloud.com/player/?url=x&%20https://www.youtube.com/embed',
    'see https://www.youtube.com/embed/Znf73dsFdC8',
    'https://player.vimeo.com.example.com/video/1',
    'https://www.youtube.com/embedded/Znf73dsFdC8',
    'https://youtube.com@example.com/embed/x',
    'https://youtube.com:443/embed/x',
    "https://www.youtube.com/embed/x\nhttps://example.com",
    'https://www.youtube.com/embed/x other'
  ].each do |invalid_url|
    context "with #{invalid_url}" do
      let(:url) { invalid_url }

      it { is_expected.not_to be_valid }
    end
  end
end
