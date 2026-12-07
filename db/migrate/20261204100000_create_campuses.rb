class CreateCampuses < ActiveRecord::Migration[8.1]
  def change
    create_table :campuses, id: :uuid do |t|
      t.references :organisation, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false
      t.string :address_line1, null: false
      t.string :address_line2
      t.string :town, null: false
      t.string :county
      t.string :postcode, null: false
      t.st_point :geopoint, geographic: true
      t.st_point :uk_geopoint, srid: 27_700
      t.datetime :discarded_at
      t.timestamps
    end
  end
end
