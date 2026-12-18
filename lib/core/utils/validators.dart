String? requiredText(String? v, [String msg = 'این فیلد الزامی است']) =>
    (v == null || v.trim().isEmpty) ? msg : null;
