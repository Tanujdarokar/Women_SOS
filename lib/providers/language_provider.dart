import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  english('en', 'English'),
  hindi('hi', 'हिंदी'),
  marathi('mr', 'मराठी'),
  gujarati('gu', 'ગુજરાતી');

  final String code;
  final String label;
  const AppLanguage(this.code, this.label);
}

class LanguageNotifier extends Notifier<AppLanguage> {
  static const String _keyLanguage = "app_language_code";

  @override
  AppLanguage build() {
    _loadLanguage();
    return AppLanguage.english;
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_keyLanguage);
    if (code != null) {
      state = AppLanguage.values.firstWhere(
        (l) => l.code == code,
        orElse: () => AppLanguage.english,
      );
    }
  }

  Future<void> setLanguage(AppLanguage language) async {
    state = language;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLanguage, language.code);
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, AppLanguage>(LanguageNotifier.new);

class AppTranslations {
  static const Map<String, Map<AppLanguage, String>> _localizedValues = {
    'app_title': {
      AppLanguage.english: 'Women SOS',
      AppLanguage.hindi: 'विमेन एसओएस',
      AppLanguage.marathi: 'वुमन एसओएस',
      AppLanguage.gujarati: 'વુમન એસઓએસ',
    },
    'home': {
      AppLanguage.english: 'Home',
      AppLanguage.hindi: 'होम',
      AppLanguage.marathi: 'मुख्य',
      AppLanguage.gujarati: 'હોમ',
    },
    'explore': {
      AppLanguage.english: 'Explore',
      AppLanguage.hindi: 'एक्सप्लोर',
      AppLanguage.marathi: 'एक्सप्लोर',
      AppLanguage.gujarati: 'એક્સપ્લોર',
    },
    'safety': {
      AppLanguage.english: 'Safety',
      AppLanguage.hindi: 'सुरक्षा',
      AppLanguage.marathi: 'सुरक्षा',
      AppLanguage.gujarati: 'સુરક્ષા',
    },
    'capture': {
      AppLanguage.english: 'Capture',
      AppLanguage.hindi: 'कैप्चर',
      AppLanguage.marathi: 'कॅप्चर',
      AppLanguage.gujarati: 'કેપ્ચર',
    },
    'dashboard': {
      AppLanguage.english: 'Dashboard',
      AppLanguage.hindi: 'डैशबोर्ड',
      AppLanguage.marathi: 'डॅशबोर्ड',
      AppLanguage.gujarati: 'ડેશબોર્ડ',
    },
    'emergency_hub': {
      AppLanguage.english: 'Emergency Hub',
      AppLanguage.hindi: 'आपातकालीन केंद्र',
      AppLanguage.marathi: 'आणीबाणी केंद्र',
      AppLanguage.gujarati: 'ઈમરજન્સી હબ',
    },
    'my_profile': {
      AppLanguage.english: 'My Profile',
      AppLanguage.hindi: 'मेरी प्रोफ़ाइल',
      AppLanguage.marathi: 'माझी प्रोफाइल',
      AppLanguage.gujarati: 'મારી પ્રોફાઇલ',
    },
    'trusted_contacts': {
      AppLanguage.english: 'Trusted Contacts',
      AppLanguage.hindi: 'विश्वसनीय संपर्क',
      AppLanguage.marathi: 'विश्वासू संपर्क',
      AppLanguage.gujarati: 'વિશ્વસનીય સંપર્કો',
    },
    'safety_tips': {
      AppLanguage.english: 'Safety Tips',
      AppLanguage.hindi: 'सुरक्षा सुझाव',
      AppLanguage.marathi: 'सुरक्षा टिप्स',
      AppLanguage.gujarati: 'સુરક્ષા ટિપ્સ',
    },
    'evidence_box': {
      AppLanguage.english: 'Evidence Box',
      AppLanguage.hindi: 'साक्ष्य बॉक्स',
      AppLanguage.marathi: 'पुरावा बॉक्स',
      AppLanguage.gujarati: 'પુરાવા બોક્સ',
    },
    'activity_history': {
      AppLanguage.english: 'Activity History',
      AppLanguage.hindi: 'गतिविधि इतिहास',
      AppLanguage.marathi: 'कामांचा इतिहास',
      AppLanguage.gujarati: 'પ્રવૃત્તિ ઇતિહાસ',
    },
    'help_center': {
      AppLanguage.english: 'Help Center',
      AppLanguage.hindi: 'सहायता केंद्र',
      AppLanguage.marathi: 'मदत केंद्र',
      AppLanguage.gujarati: 'મદદ કેન્દ્ર',
    },
    'about_app': {
      AppLanguage.english: 'About App',
      AppLanguage.hindi: 'ऐप के बारे में',
      AppLanguage.marathi: 'अ‍ॅपबद्दल',
      AppLanguage.gujarati: 'એપ્લિકેશન વિશે',
    },
    'logout': {
      AppLanguage.english: 'Logout',
      AppLanguage.hindi: 'लॉगआउट',
      AppLanguage.marathi: 'लॉगआउट',
      AppLanguage.gujarati: 'લૉગ આઉટ',
    },
    'login_register': {
      AppLanguage.english: 'Sign In / Register',
      AppLanguage.hindi: 'साइन इन / रजिस्टर',
      AppLanguage.marathi: 'साइन इन / नोंदणी',
      AppLanguage.gujarati: 'સાઇન ઇન / રજીસ્ટર',
    },
    'trigger_sos': {
      AppLanguage.english: 'TRIGGER SOS',
      AppLanguage.hindi: 'एसओएस चालू करें',
      AppLanguage.marathi: 'एसओएस ट्रिगर करा',
      AppLanguage.gujarati: 'એસઓએસ શરૂ કરો',
    },
    'siren_alarm': {
      AppLanguage.english: 'SIREN ALARM',
      AppLanguage.hindi: 'साइरन अलार्म',
      AppLanguage.marathi: 'सायरेन अलार्म',
      AppLanguage.gujarati: 'સાઇરન એલાર્મ',
    },
    'shake_sos': {
      AppLanguage.english: 'SHAKE TO SOS',
      AppLanguage.hindi: 'एसओएस के लिए हिलाएं',
      AppLanguage.marathi: 'एसओएससाठी फोन हलवा',
      AppLanguage.gujarati: 'એસઓએસ માટે ફોન હલાવો',
    },
    'share_location': {
      AppLanguage.english: 'SHARE LOCATION',
      AppLanguage.hindi: 'लोकेशन साझा करें',
      AppLanguage.marathi: 'स्थान शेअर करा',
      AppLanguage.gujarati: 'લોકેશન શેર કરો',
    },
    'select_language': {
      AppLanguage.english: 'Select Language',
      AppLanguage.hindi: 'भाषा चुनें',
      AppLanguage.marathi: 'भाषा निवडा',
      AppLanguage.gujarati: 'ભાષા પસંદ કરો',
    },
    'language': {
      AppLanguage.english: 'Language',
      AppLanguage.hindi: 'भाषा',
      AppLanguage.marathi: 'भाषा',
      AppLanguage.gujarati: 'ભાષા',
    },
    'welcome_title': {
      AppLanguage.english: 'Women Safety & Assistance',
      AppLanguage.hindi: 'महिला सुरक्षा और सहायता',
      AppLanguage.marathi: 'महिला सुरक्षा आणि मदत',
      AppLanguage.gujarati: 'મહિલા સુરક્ષા અને સહાય',
    },
    'emergency_contacts': {
      AppLanguage.english: 'Emergency Contacts',
      AppLanguage.hindi: 'आपातकालीन संपर्क',
      AppLanguage.marathi: 'आणीबाणी संपर्क',
      AppLanguage.gujarati: 'ઈમરજન્સી સંપર્કો',
    },
    'safety_tools': {
      AppLanguage.english: 'Safety Tools',
      AppLanguage.hindi: 'सुरक्षा उपकरण',
      AppLanguage.marathi: 'सुरक्षा साधने',
      AppLanguage.gujarati: 'સુરક્ષા ટૂલ્સ',
    },
    'quick_services': {
      AppLanguage.english: 'Quick Services',
      AppLanguage.hindi: 'त्वरित सेवाएं',
      AppLanguage.marathi: 'जलद सेवा',
      AppLanguage.gujarati: 'ઝડપી સેવાઓ',
    },
    'fake_call': {
      AppLanguage.english: 'Fake Call',
      AppLanguage.hindi: 'नकली कॉल',
      AppLanguage.marathi: 'बनावट कॉल',
      AppLanguage.gujarati: 'ફેક કોલ',
    },
    'safety_timer': {
      AppLanguage.english: 'Safety Timer',
      AppLanguage.hindi: 'सुरक्षा टाइमर',
      AppLanguage.marathi: 'सुरक्षा टायमर',
      AppLanguage.gujarati: 'સુરક્ષા ટાઇમર',
    },
    'cancel_timer': {
      AppLanguage.english: 'Cancel Timer',
      AppLanguage.hindi: 'टाइमर रद्द करें',
      AppLanguage.marathi: 'टायमर रद्द करा',
      AppLanguage.gujarati: 'ટાઇમર રદ કરો',
    },
    'offline_sms_sos': {
      AppLanguage.english: 'Offline SMS SOS',
      AppLanguage.hindi: 'ऑफ़लाइन एसएमएस एसओएस',
      AppLanguage.marathi: 'ऑफलाईन एसएमएस एसओएस',
      AppLanguage.gujarati: 'ઓફલાઇન એસઓએસ',
    },
    'police': {
      AppLanguage.english: 'Police',
      AppLanguage.hindi: 'पुलिस',
      AppLanguage.marathi: 'पोलीस',
      AppLanguage.gujarati: 'પોલીસ',
    },
    'ambulance': {
      AppLanguage.english: 'Ambulance',
      AppLanguage.hindi: 'एम्बुलेंस',
      AppLanguage.marathi: 'रुग्णवाहिका',
      AppLanguage.gujarati: 'એમ્બ્યુલન્સ',
    },
    'fire': {
      AppLanguage.english: 'Fire',
      AppLanguage.hindi: 'दमकल',
      AppLanguage.marathi: 'अग्निशामक',
      AppLanguage.gujarati: 'ફાયર',
    },
    'guardian': {
      AppLanguage.english: 'Guardian',
      AppLanguage.hindi: 'अभिभावक',
      AppLanguage.marathi: 'पालक',
      AppLanguage.gujarati: 'વાલી',
    },
    'tracking': {
      AppLanguage.english: 'Tracking',
      AppLanguage.hindi: 'ट्रैकिंग',
      AppLanguage.marathi: 'ट्रॅकिंग',
      AppLanguage.gujarati: 'ટ્રેકિંગ',
    },
    'more': {
      AppLanguage.english: 'More',
      AppLanguage.hindi: 'अधिक',
      AppLanguage.marathi: 'अधिक',
      AppLanguage.gujarati: 'વધુ',
    },
    'cancel': {
      AppLanguage.english: 'CANCEL',
      AppLanguage.hindi: 'रद्द करें',
      AppLanguage.marathi: 'रद्द करा',
      AppLanguage.gujarati: 'રદ કરો',
    },
    'save': {
      AppLanguage.english: 'SAVE',
      AppLanguage.hindi: 'सहेजें',
      AppLanguage.marathi: 'जतन करा',
      AppLanguage.gujarati: 'સાચવો',
    },
    'add_contact': {
      AppLanguage.english: 'Add Contact',
      AppLanguage.hindi: 'संपर्क जोड़ें',
      AppLanguage.marathi: 'संपर्क जोडा',
      AppLanguage.gujarati: 'સંપર્ક ઉમેરો',
    },
    'profile_settings': {
      AppLanguage.english: 'Profile Settings',
      AppLanguage.hindi: 'प्रोफाइल सेटिंग्स',
      AppLanguage.marathi: 'प्रोफाइल सेटिंग्ज',
      AppLanguage.gujarati: 'પ્રોફાઇલ સેટિંગ્સ',
    },
    'full_name': {
      AppLanguage.english: 'Full Name',
      AppLanguage.hindi: 'पूरा नाम',
      AppLanguage.marathi: 'पूर्ण नाव',
      AppLanguage.gujarati: 'પૂરૂ નામ',
    },
    'email_address': {
      AppLanguage.english: 'Email Address',
      AppLanguage.hindi: 'ईमेल पता',
      AppLanguage.marathi: 'ईमेल पत्ता',
      AppLanguage.gujarati: 'ઇમેઇલ સરનામું',
    },
    'phone_number': {
      AppLanguage.english: 'Phone Number',
      AppLanguage.hindi: 'फोन नंबर',
      AppLanguage.marathi: 'फोन नंबर',
      AppLanguage.gujarati: 'ફોન નંબર',
    },
    'notifications': {
      AppLanguage.english: 'Notifications',
      AppLanguage.hindi: 'सूचनाएं',
      AppLanguage.marathi: 'सूचना',
      AppLanguage.gujarati: 'નોટિફિકેશન્સ',
    },
  };

  static String tr(String key, AppLanguage lang) {
    return _localizedValues[key]?[lang] ?? _localizedValues[key]?[AppLanguage.english] ?? key;
  }
}
