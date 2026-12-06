require 'prawn'

class RecipePdf
  include ActionView::Helpers::SanitizeHelper
  include TextHelper

  FONT_PATHS = {
    normal: Rails.root.join('lib/assets/pdf_fonts/Sentinel-Book.ttf').to_s,
    italic: Rails.root.join('lib/assets/pdf_fonts/Sentinel-BookItalic.ttf').to_s,
    bold: Rails.root.join('lib/assets/pdf_fonts/Sentinel-Semibold.ttf').to_s,
    bold_italic: Rails.root.join('lib/assets/pdf_fonts/Sentinel-SemiboldItalic.ttf').to_s
  }.freeze

  def initialize(recipe)
    @recipe = recipe
  end

  def render
    pdf = Prawn::Document.new
    pdf.font_families.update('Sentinel' => FONT_PATHS)
    pdf.font 'Sentinel'
    pdf.fallback_fonts ['Times-Roman']

    pdf.text @recipe.title, size: 32, style: :bold
    pdf.move_down 8

    pdf.default_leading 6

    if @recipe.description.present?
      pdf.text @recipe.description
      pdf.move_down 8
    end

    pdf.text 'Ingredients', size: 18, style: :bold
    @recipe.ingredients.to_s.lines.each do |line|
      pdf.text line.gsub(/#+ (.+)/, '<b>\1</b>'), inline_format: true
    end
    pdf.move_down 8

    pdf.text 'Instructions', size: 18, style: :bold
    pdf.text plain_text_from_markdown(@recipe.instructions).strip
    pdf.move_down 8

    if details?
      pdf.text 'Details', size: 18, style: :bold
      pdf.text "Source: #{remove_url_head @recipe.source}" if @recipe.source.present?
      pdf.text "Author: #{@recipe.author}" if @recipe.author.present?
      pdf.text "Yield: #{@recipe.serves}" if @recipe.serves.present?
      pdf.move_down 8
    end

    if @recipe.notes.present?
      pdf.text 'Notes', size: 18, style: :bold
      pdf.text @recipe.notes
      pdf.move_down 8
    end

    pdf.text "Saved from Noodles — one place for all your recipes. <u><link href='https://getnoodl.es'>https://getnoodl.es</link></u>",
             inline_format: true, color: '585e67'

    pdf.render
  end

  private

  def details?
    @recipe.slice(:source, :author, :serves).values.join.present?
  end
end
