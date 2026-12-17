import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class PhotoLibraryCategory {
  const PhotoLibraryCategory({required this.id, required this.titleAr, required this.titleEn, required this.titleFr, required this.titleEs});
  final String id, titleAr, titleEn, titleFr, titleEs;
  String titleFor(String language) => switch (language) {'en' => titleEn, 'fr' => titleFr, 'es' => titleEs, _ => titleAr};
}

class PhotoLibraryItem {
  const PhotoLibraryItem({required this.category, required this.title, required this.assetPath, required this.author, required this.license, required this.sourceUrl});
  final String category, title, assetPath, author, license, sourceUrl;
}

const photoLibraryCategories = <PhotoLibraryCategory>[
  PhotoLibraryCategory(id: 'city', titleAr: 'المدن', titleEn: 'Cities', titleFr: 'Villes', titleEs: 'Ciudades'),
  PhotoLibraryCategory(id: 'food', titleAr: 'المطبخ', titleEn: 'Cuisine', titleFr: 'Cuisine', titleEs: 'Cocina'),
  PhotoLibraryCategory(id: 'arch', titleAr: 'العمارة', titleEn: 'Architecture', titleFr: 'Architecture', titleEs: 'Arquitectura'),
  PhotoLibraryCategory(id: 'culture', titleAr: 'الثقافة', titleEn: 'Culture', titleFr: 'Culture', titleEs: 'Cultura'),
  PhotoLibraryCategory(id: 'nature', titleAr: 'الطبيعة', titleEn: 'Nature', titleFr: 'Nature', titleEs: 'Naturaleza'),
  PhotoLibraryCategory(id: 'craft', titleAr: 'الصناعة التقليدية', titleEn: 'Traditional crafts', titleFr: 'Artisanat', titleEs: 'Artesanía'),
  PhotoLibraryCategory(id: 'transport', titleAr: 'النقل', titleEn: 'Transport', titleFr: 'Transport', titleEs: 'Transporte'),
];

const photoLibraryItems = <PhotoLibraryItem>[
  PhotoLibraryItem(category: 'city', title: 'Marrakech', assetPath: 'assets/images/collection/city/city_marrakech.jpg', author: 'Petar Milošević', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Lamp_maker,_Medina_of_Marrakech.jpg'),
  PhotoLibraryItem(category: 'city', title: 'Rabat', assetPath: 'assets/images/collection/city/city_rabat.jpg', author: 'RACHID BAYA', license: 'CC BY-SA 3.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Sunset_at_the_beach_in_Rabat_city.jpg'),
  PhotoLibraryItem(category: 'city', title: 'Agadir', assetPath: 'assets/images/collection/city/city_agadir.jpg', author: 'DRAGANCESTIC', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Agadir_city_beach,_Morocco.jpg'),
  PhotoLibraryItem(category: 'city', title: 'Tangier', assetPath: 'assets/images/collection/city/city_tangier.jpg', author: 'رشيدة رقي', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Tanger_medina.jpg'),
  PhotoLibraryItem(category: 'city', title: 'Larache', assetPath: 'assets/images/collection/city/city_larache.jpg', author: 'Firdaouss1113', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Larache_city.jpg'),
  PhotoLibraryItem(category: 'city', title: 'Asilah', assetPath: 'assets/images/collection/city/city_asilah.jpg', author: 'Risingmoon123', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Asilah_city.jpg'),
  PhotoLibraryItem(category: 'city', title: 'Ouarzazate', assetPath: 'assets/images/collection/city/city_ouarzazate.jpg', author: 'GuHKS', license: 'CC BY-SA 3.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Ouarzazate_city,_Morocco..jpg'),
  PhotoLibraryItem(category: 'city', title: 'Fes', assetPath: 'assets/images/collection/city/city_fes.jpg', author: 'Leon petrosyan', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Morocco_Fes_the_old_city_1.jpg'),
  PhotoLibraryItem(category: 'city', title: 'Essaouira', assetPath: 'assets/images/collection/city/city_essaouira.jpg', author: 'Karl Oppolzer', license: 'CC BY-SA 3.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Morocco_street_scene_with_city_gate_2.JPG'),
  PhotoLibraryItem(category: 'food', title: 'Tagine Chicken', assetPath: 'assets/images/collection/food/food_tagine_chicken.jpg', author: 'Solima arizo', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Tajine_de_poulet_et_olives.jpg'),
  PhotoLibraryItem(category: 'food', title: 'Couscous', assetPath: 'assets/images/collection/food/food_couscous.jpg', author: 'Rokya', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Couscous_Fez.JPG'),
  PhotoLibraryItem(category: 'food', title: 'Harira', assetPath: 'assets/images/collection/food/food_harira.jpg', author: 'AxlsPacific', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Maroka%C5%84ska_Harira_z_dodatkami.jpg'),
  PhotoLibraryItem(category: 'food', title: 'Tanjia', assetPath: 'assets/images/collection/food/food_tanjia.jpg', author: 'User:mamafaticuisine.over-blog.com/', license: 'Public domain', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Tangia_Marrakchia.JPG'),
  PhotoLibraryItem(category: 'food', title: 'Mint Tea', assetPath: 'assets/images/collection/food/food_mint_tea.jpg', author: 'Martadellalibera', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Moroccan_mint_tea.jpg'),
  PhotoLibraryItem(category: 'food', title: 'Msemen', assetPath: 'assets/images/collection/food/food_msemen.jpg', author: 'Mounir Neddi', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:A_woman_from_Morocco_prepares_Msemen.jpg'),
  PhotoLibraryItem(category: 'food', title: 'Baghrir', assetPath: 'assets/images/collection/food/food_baghrir.jpg', author: 'Samira hiba', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:%D8%A8%D8%BA%D8%B1%D9%8A%D8%B1_%D8%B1%D9%85%D8%B6%D8%A7%D9%86%D9%8A.jpg'),
  PhotoLibraryItem(category: 'food', title: 'Chebakia', assetPath: 'assets/images/collection/food/food_chebakia.jpg', author: 'Werner100359', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Fes-Morocco_08.jpg'),
  PhotoLibraryItem(category: 'food', title: 'Kaab Ghazal', assetPath: 'assets/images/collection/food/food_kaab_ghazal.jpg', author: 'Kasparrox', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Kaab_El_Ghazal_the_famous_traditional_moroccan_cookies.jpg'),
  PhotoLibraryItem(category: 'arch', title: 'Hassan2', assetPath: 'assets/images/collection/arch/arch_hassan2.jpg', author: 'Walaadari', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Maroc,_Mosqu%C3%A9e_Hassan_2,_Grand_Casablanca.jpg'),
  PhotoLibraryItem(category: 'arch', title: 'Qarawiyyin', assetPath: 'assets/images/collection/arch/arch_qarawiyyin.jpg', author: 'R Prazeres', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Qarawiyyin_Mosque_DSCF4227.jpg'),
  PhotoLibraryItem(category: 'arch', title: 'Koutoubia', assetPath: 'assets/images/collection/arch/arch_koutoubia.jpg', author: 'Marcin Sochacki (Wanted)', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Koutoubia_Mosque,Marrakech,Morocco.jpg'),
  PhotoLibraryItem(category: 'arch', title: 'Hassan Tower', assetPath: 'assets/images/collection/arch/arch_hassan_tower.jpg', author: 'barna421 / Quentin Drèze from Andenne, Belgium', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Tour_Hassan-Rabat_cropped.jpg'),
  PhotoLibraryItem(category: 'arch', title: 'Ben Youssef', assetPath: 'assets/images/collection/arch/arch_ben_youssef.jpg', author: 'Parsifall', license: 'CC BY-SA 3.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Marrakech,_Medersa_Ben_Youssef_01.jpg'),
  PhotoLibraryItem(category: 'arch', title: 'Bahia', assetPath: 'assets/images/collection/arch/arch_bahia.jpg', author: 'Citizen59 from Tunis, Tunisie', license: 'CC BY-SA 2.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Palais_Bahia_%C3%A0_Marrakech_(2382482268).jpg'),
  PhotoLibraryItem(category: 'arch', title: 'Bab Mansour', assetPath: 'assets/images/collection/arch/arch_bab_mansour.jpg', author: 'Sufiane', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Bab_Mansour_meknes.jpg'),
  PhotoLibraryItem(category: 'culture', title: 'Djellaba', assetPath: 'assets/images/collection/culture/culture_djellaba.jpg', author: 'Amine Charnoubi', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Moroccan_djellaba.jpg'),
  PhotoLibraryItem(category: 'culture', title: 'Caftan', assetPath: 'assets/images/collection/culture/culture_caftan.jpg', author: 'Emeraldeyes987', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Morocco_Caftan.jpg'),
  PhotoLibraryItem(category: 'culture', title: 'Haik', assetPath: 'assets/images/collection/culture/culture_haik.jpg', author: 'Louis Auguste Girardot (français, 1858 - 1933)', license: 'Public domain', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Femme_du_Maroc_et_sa_fille.png'),
  PhotoLibraryItem(category: 'culture', title: 'Andalusian', assetPath: 'assets/images/collection/culture/culture_andalusian.jpg', author: 'עמנואל בן חיים', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Al-M%C3%A1ya_(Morocco).png'),
  PhotoLibraryItem(category: 'culture', title: 'Wedding', assetPath: 'assets/images/collection/culture/culture_wedding.jpg', author: 'Brahim FARAJI', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Henna_in_Moroccan_wedding.jpg'),
  PhotoLibraryItem(category: 'culture', title: 'Fes Festival', assetPath: 'assets/images/collection/event/event_fes_festival.jpg', author: 'Hakim-agh', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Aissawa_Festival_Fes_Moroccan.jpg'),
  PhotoLibraryItem(category: 'culture', title: 'Gnawa', assetPath: 'assets/images/collection/event/event_gnawa.jpg', author: 'Anderson sady', license: 'CC BY-SA 3.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Gnaoua_(Gnawa)_musicians_performing_during_the_2010_Gnaoua_festival_in_the_city_of_Essaouira,_Morocco.jpg'),
  PhotoLibraryItem(category: 'nature', title: 'High Atlas', assetPath: 'assets/images/collection/nature/nature_high_atlas.jpg', author: 'Mounir Neddi', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Djebel_Ayachi,_Eastern_High_Atlas,_Morocco.jpg'),
  PhotoLibraryItem(category: 'nature', title: 'Rif', assetPath: 'assets/images/collection/nature/nature_rif.jpg', author: 'Der-Herr-Simo-95', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:A_snowy_day_in_the_Rif_Mountains.jpg'),
  PhotoLibraryItem(category: 'nature', title: 'Merzouga', assetPath: 'assets/images/collection/nature/nature_merzouga.jpg', author: 'Brahim FARAJI', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Brahim_FARAJI_-_SAHARA_is_coming-_Merzouga_-_Morocco_-_%D8%A7%D9%84%D8%B5%D8%AD%D8%B1%D8%A7%D8%A1_%D9%82%D8%A7%D8%AF%D9%85%D8%A9_-_%D9%85%D8%B1%D8%B2%D9%88%D9%83%D8%A9_-_%D8%A7%D9%84%D9%85%D8%BA%D8%B1%D8%A8.jpg'),
  PhotoLibraryItem(category: 'nature', title: 'Oasis', assetPath: 'assets/images/collection/nature/nature_oasis.jpg', author: 'Elena Tatiana Chis', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Tinghir_oasis_Morocco.jpg'),
  PhotoLibraryItem(category: 'nature', title: 'Ouzoud', assetPath: 'assets/images/collection/nature/nature_ouzoud.jpg', author: 'Antony Stanley', license: 'CC BY-SA 2.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Ouzoud_Waterfall.jpg'),
  PhotoLibraryItem(category: 'nature', title: 'Cedar', assetPath: 'assets/images/collection/nature/nature_cedar.jpg', author: 'Der-Herr-Simo-95', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Cedar_forest,_Morocco.jpg'),
  PhotoLibraryItem(category: 'nature', title: 'Argan', assetPath: 'assets/images/collection/nature/nature_argan.jpg', author: 'Elena Tatiana Chis', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Argan_trees_Morocco.jpg'),
  PhotoLibraryItem(category: 'craft', title: 'Zellige', assetPath: 'assets/images/collection/craft/craft_zellige.jpg', author: 'Orlysi', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Moroccan_zellige_in_Fes.jpg'),
  PhotoLibraryItem(category: 'craft', title: 'Pottery', assetPath: 'assets/images/collection/craft/craft_pottery.jpg', author: 'Bernhard Holub', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Pottery_Tamegroute_Morocco_2012b.jpg'),
  PhotoLibraryItem(category: 'craft', title: 'Carpet', assetPath: 'assets/images/collection/craft/craft_carpet.jpg', author: 'مصطفى ملو', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:A_Berber_carpet.jpg'),
  PhotoLibraryItem(category: 'craft', title: 'Leather', assetPath: 'assets/images/collection/craft/craft_leather.jpg', author: 'AmiraAdel93', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:The_Tanner_at_Work.jpg'),
  PhotoLibraryItem(category: 'craft', title: 'Clay', assetPath: 'assets/images/collection/craft/craft_clay.jpg', author: 'Daderot', license: 'Public domain', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Footed_bowl,_Udjda_region,_Morocco,_1840s,_clay_-_National_Museum_of_Natural_History,_United_States_-_DSC00460.jpg'),
  PhotoLibraryItem(category: 'craft', title: 'Basket', assetPath: 'assets/images/collection/craft/craft_basket.jpg', author: 'RoubinakiM', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Moroccan_berber_baskets.jpg'),
  PhotoLibraryItem(category: 'transport', title: 'Train', assetPath: 'assets/images/collection/transport/transport_train.jpg', author: 'Kabelleger / David Gubler (http://www.bahnbilder.ch)', license: 'CC BY-SA 3.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:ONCF_DH_370_with_passenger_train_near_Oued-Metlili.jpg'),
  PhotoLibraryItem(category: 'transport', title: 'Grand Taxi', assetPath: 'assets/images/collection/transport/transport_grand_taxi.jpg', author: 'Adamahi2020', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Grand_taxi_Morocco.jpg'),
  PhotoLibraryItem(category: 'transport', title: 'Petit Taxi', assetPath: 'assets/images/collection/transport/transport_petit_taxi.jpg', author: 'Adam Jones, Ph.D.', license: 'CC BY-SA 3.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Petit_Taxi_(Regular_Taxi)_-_Outside_Train_Station_-_Fez_-_Morocco.jpg'),
  PhotoLibraryItem(category: 'transport', title: 'Port', assetPath: 'assets/images/collection/transport/transport_port.jpg', author: 'Boubloub', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Morocco_Tangier_Port.jpg'),
  PhotoLibraryItem(category: 'transport', title: 'Bike', assetPath: 'assets/images/collection/transport/transport_bike.jpg', author: 'Flickr user: David Dennis https://www.flickr.com/photos/davidden/', license: 'CC BY-SA 2.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Man_with_Bike_in_Marrakech.jpg'),
  PhotoLibraryItem(category: 'transport', title: 'Bus', assetPath: 'assets/images/collection/transport/transport_bus.jpg', author: 'Casabus', license: 'CC BY-SA 4.0', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Arret_Mdinabus.jpg'),
];

class PhotoLibraryScreen extends StatelessWidget {
  const PhotoLibraryScreen({super.key});

  String _pageTitle(String language) => switch (language) {
    'en' => 'The Complete Moroccan Tourism Guide',
    'fr' => 'Guide complet du tourisme marocain',
    'es' => 'Guía completa del turismo marroquí',
    _ => 'دليل السياحة المغربية الشامل',
  };

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return Directionality(
      textDirection: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: DefaultTabController(
        length: photoLibraryCategories.length,
        child: Scaffold(
          appBar: AppBar(
            title: Text(_pageTitle(language), maxLines: 2, overflow: TextOverflow.ellipsis),
            bottom: TabBar(isScrollable: true, tabAlignment: TabAlignment.start,
              tabs: [for (final category in photoLibraryCategories) Tab(text: category.titleFor(language))]),
          ),
          body: TabBarView(children: [
            for (final category in photoLibraryCategories)
              LayoutBuilder(builder: (context, constraints) {
                final columns = constraints.maxWidth >= 600 ? 3 : 2;
                final entries = photoLibraryItems.where((item) => item.category == category.id).toList(growable: false);
                return GridView.builder(
                  key: PageStorageKey<String>('photo-library-${category.id}'),
                  padding: const EdgeInsets.all(12),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: .88),
                  itemCount: entries.length,
                  itemBuilder: (context, index) => _PhotoCard(item: entries[index], onTap: () => _showDetails(context, entries[index], language)),
                );
              }),
          ]),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context, PhotoLibraryItem item, String language) {
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      builder: (context) => Directionality(
        textDirection: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            ClipRRect(borderRadius: BorderRadius.circular(18), child: AspectRatio(aspectRatio: 16 / 10, child: Image.asset(item.assetPath, fit: BoxFit.cover))),
            const SizedBox(height: 14),
            Text(item.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            _CreditLine(label: language == 'ar' ? 'المؤلف' : language == 'fr' ? 'Auteur' : language == 'es' ? 'Autor' : 'Author', value: item.author),
            _CreditLine(label: language == 'ar' ? 'الترخيص' : language == 'fr' ? 'Licence' : language == 'es' ? 'Licencia' : 'License', value: item.license),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => launchUrl(Uri.parse(item.sourceUrl), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new),
              label: Text(language == 'ar' ? 'فتح مصدر الصورة' : language == 'fr' ? 'Ouvrir la source' : language == 'es' ? 'Abrir la fuente' : 'Open source'),
            ),
          ]),
        ),
      ),
    );
  }
}

class _CreditLine extends StatelessWidget {
  const _CreditLine({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 90, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
      Expanded(child: Text(value)),
    ]),
  );
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.item, required this.onTap});
  final PhotoLibraryItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white, borderRadius: BorderRadius.circular(16), clipBehavior: Clip.antiAlias, elevation: 2,
    child: InkWell(onTap: onTap, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(child: Image.asset(item.assetPath, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE8ECEF), child: Center(child: Icon(Icons.broken_image_outlined))))),
      Padding(padding: const EdgeInsets.fromLTRB(10, 9, 10, 10), child: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
    ])),
  );
}
