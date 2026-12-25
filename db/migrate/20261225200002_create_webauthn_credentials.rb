class CreateWebauthnCredentials < ActiveRecord::Migration[8.1]
  def change
    create_table :webauthn_credentials do |t|
      t.string :external_id, null: false
      t.string :name, null: false
      t.text :public_key, null: false
      t.bigint :sign_count, null: false, default: 0
      t.references :user, null: false, foreign_key: true
      t.integer :authentication_factor, limit: 1, null: false, default: 0
      t.boolean :discoverable, null: false, default: false
      t.boolean :uv_initialized, null: false, default: false

      t.timestamps
    end

    add_index :webauthn_credentials, :external_id, unique: true
  end
end
