class CompanyBranding {
  static const yours = 'YOURS';
  static const kriyaVentures = 'KRIYA VENTURES';

  static String normalizeCompany(String? raw) {
    final value = (raw ?? '').trim().toUpperCase();
    if (value == 'YOURS') return yours;
    if (value == 'KRIYA VENTURES') return kriyaVentures;
    if (value == 'LUXO VILLA') return kriyaVentures;
    if (value == 'AMOREMOIRA') return kriyaVentures;
    return yours;
  }

  static String logoForCompany(String? raw) {
    final company = normalizeCompany(raw);
    if (company == kriyaVentures) {
      return 'assets/images/kriya_ventures_logo.png';
    }
    return 'assets/images/yours_logo.png';
  }
}
