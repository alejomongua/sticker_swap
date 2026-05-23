require 'rails_helper'

RSpec.describe Sticker, type: :model do
  describe ".catalog_order" do
    it "orders stickers by the configured prefix sequence" do
      pan = create(:sticker, prefix: "PAN", number: 10_002)
      sco = create(:sticker, prefix: "SCO", number: 10_004)
      arg = create(:sticker, prefix: "ARG", number: 10_001)
      mex = create(:sticker, prefix: "MEX", number: 10_003)
      fwc = create(:sticker, prefix: "FWC", number: 10_005)
      cc = create(:sticker, prefix: "CC", number: 10_006)
      blank_fwc = create(:sticker, prefix: "", number: 10_000)
      unknown = create(:sticker, prefix: "ZZZ", number: 1)

      scoped_catalog = described_class.where(id: [ blank_fwc.id, fwc.id, cc.id, mex.id, sco.id, arg.id, pan.id, unknown.id ])

      expect(scoped_catalog.catalog_order.to_a).to eq([ blank_fwc, fwc, mex, sco, arg, pan, cc, unknown ])
    end
  end

  it 'parses a code with prefix and number' do
    expect(described_class.split_code('arg 12')).to eq([ 'ARG', 12 ])
  end

  it 'parses codes with three-letter prefixes' do
    expect(described_class.split_code('fwc-3')).to eq([ 'FWC', 3 ])
  end

  it 'formats codes without prefix with a leading zero when needed' do
    sticker = build(:sticker, prefix: '', number: 7)

    expect(sticker.code).to eq('07')
  end
end
