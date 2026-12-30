# frozen_string_literal: true

module BulkImports
  NormalizedRecipe = Data.define(
    :title,
    :description,
    :ingredients,
    :instructions,
    :notes,
    :source,
    :author,
    :serves,
    :favorite,
    :collections,
    :image,
    :created_at
  ) do
    def self.build(
      title:,
      description: nil,
      ingredients: nil,
      instructions: nil,
      notes: nil,
      source: nil,
      author: nil,
      serves: nil,
      favorite: false,
      collections: [],
      image: nil,
      created_at: nil
    )
      new(
        title: title,
        description: description,
        ingredients: ingredients,
        instructions: instructions,
        notes: notes,
        source: source,
        author: author,
        serves: serves,
        favorite: favorite,
        collections: Array(collections),
        image: image,
        created_at: created_at
      )
    end
  end
end
