// All 26 letters A-Z
const List<String> letters = [
  'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
  'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z'
];

// All 10 numbers 0-9
const List<String> numbers = [
  '0', '1', '2', '3', '4', '5', '6', '7', '8', '9'
];

// Control gestures
const List<String> controls = ['space', 'del', 'nothing'];

// Control mappings
const Map<String, String> controlMappings = {
  'space': 'SPACE',
  'del': 'BACKSPACE',
  'nothing': 'SEND',
  'Y': 'MODE_SWITCH',
};

// All gesture classes (must match model training order)
const List<String> allClasses = [
  ...letters,
  ...numbers,
  ...controls,
];

// Number of classes
const int numClasses = 39; // 26 letters + 10 numbers + 3 controls

// Model configuration
const String modelPath = 'assets/models/sign_language_model.tflite';
const double confidenceThreshold = 0.85;
const double defaultHoldTime = 1.5; // seconds
const double minHoldTime = 0.5;
const double maxHoldTime = 3.0;

// Camera configuration
const int cameraWidth = 640;
const int cameraHeight = 480;

// Word prediction dictionary (300+ common words)
const List<String> commonWords = [
  // Greetings & Courtesy
  "hello", "hi", "hey", "goodbye", "bye", "thanks", "thank", "you",
  "please", "sorry", "excuse", "me", "welcome", "pardon",
  
  // Common verbs
  "are", "is", "am", "was", "were", "be", "been", "have", "has", "had",
  "do", "does", "did", "can", "could", "will", "would", "should",
  "may", "might", "must", "go", "going", "went", "come", "coming",
  "get", "got", "make", "made", "take", "took", "see", "saw", "know",
  "think", "want", "need", "help", "like", "love", "feel",
  
  // Time & Days
  "time", "today", "tomorrow", "yesterday", "now", "later", "soon",
  "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday",
  "morning", "afternoon", "evening", "night", "day", "week", "month", "year",
  
  // Questions
  "what", "when", "where", "who", "why", "which", "how", "whose",
  "whom", "question", "answer", "ask", "tell", "said", "say",
  "mean", "means", "understand", "explain", "repeat", "again",
  
  // Emotions & States
  "good", "great", "fine", "okay", "bad", "terrible", "happy", "sad",
  "angry", "mad", "glad", "excited", "bored", "tired", "sick",
  "hungry", "thirsty", "full", "empty", "ready", "busy", "free",
  "hot", "cold", "warm", "cool", "better", "worse", "best", "worst",
  
  // People & Relationships
  "person", "people", "family", "friend", "mother", "father", "mom",
  "dad", "brother", "sister", "child", "baby", "adult", "man",
  "woman", "boy", "girl", "doctor", "teacher", "student",
  
  // Places
  "home", "house", "work", "school", "hospital", "store", "shop",
  "restaurant", "cafe", "bank", "office", "room", "bathroom",
  "kitchen", "bedroom", "place", "here", "there", "where",
  
  // Common nouns
  "thing", "things", "something", "nothing", "everything", "anything",
  "water", "food", "drink", "eat", "money", "phone", "computer",
  "car", "bus", "train", "bike", "book", "paper", "pen",
  
  // Actions
  "call", "text", "message", "talk", "speak", "listen", "hear",
  "watch", "look", "read", "write", "study", "learn", "teach",
  "work", "play", "rest", "sleep", "wake", "walk", "run",
  
  // Numbers & Quantities
  "one", "two", "three", "four", "five", "many", "much", "some", "few",
  
  // Adjectives
  "big", "small", "large", "little", "tall", "short", "long",
  "new", "old", "young", "fast", "slow", "quick", "easy", "hard",
  "nice", "beautiful", "clean", "dirty", "right", "wrong",
  
  // Connectors
  "the", "and", "but", "or", "so", "if", "because", "for", "with",
  "without", "about", "from", "into", "before", "after",
  
  // Medical
  "hurt", "pain", "medicine", "pill", "nurse", "emergency", "urgent",
];

// Default quick phrases
const List<String> defaultQuickPhrases = [
  "Hello, how are you?",
  "Thank you very much!",
  "I need help please.",
  "Can you repeat that?",
  "Nice to meet you.",
  "Have a great day!",
  "I understand.",
  "Please wait a moment.",
  "Excuse me, sorry.",
  "Goodbye, see you later!",
];

// App configuration
const String appName = 'HandTalk';
const String appVersion = '1.0.0';
const int maxHistoryItems = 50;
const int maxContacts = 20;

// TTS configuration
const double ttsRate = 1.0;
const double ttsVolume = 1.0;
const String ttsLanguage = 'en-US';
