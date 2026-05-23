namespace :demo do
  desc "Carga catalogo y datos demo de desarrollo para probar intercambios en local"
  task seed: :environment do
    abort "demo:seed solo se puede ejecutar en development" unless Rails.env.development?

    load Rails.root.join("db/seeds.rb")
    require Rails.root.join("db/seeds/development_demo").to_s

    StickerSwap::DevelopmentDemoSeed.run!
  end
end
