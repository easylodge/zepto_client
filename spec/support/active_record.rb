ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")

# Mirrors the table the install generator's migration creates
# (lib/generators/templates/create_zepto_payment_request.rb). Keep the two in step.
ActiveRecord::Schema.define do
  self.verbose = false

  create_table :zepto_payment_requests do |t|
    t.string :payment_reference
    t.integer :repayment_id
    t.string :status
    t.timestamps
  end
end
