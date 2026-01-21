"""
🤟 Hand Sign Language Detection - Streamlit Web Application
Real-time hand gesture recognition with smart typing, TTS, and more!
"""

import streamlit as st
import cv2
import numpy as np
import mediapipe as mp
import tensorflow as tf
from PIL import Image
import threading
import time
import json
import os
from datetime import datetime
from collections import deque
import pyttsx3
from streamlit_webrtc import webrtc_streamer, VideoProcessorBase, RTCConfiguration
import av

# Import configuration
import config

# ============================
# Configuration & Classes
# ============================

class SmartTypingEngine:
    """Intelligent typing engine with hold-to-type, mode switching, and predictions"""
    
    def __init__(self, hold_time=1.0, confidence_threshold=0.70):
        self.hold_time = hold_time
        self.confidence_threshold = confidence_threshold
        self.text = ""
        self.mode = "LETTER"  # LETTER or NUMBER
        self.last_detection = None
        self.hold_start = None
        self.detection_buffer = deque(maxlen=10)
        
    def process_detection(self, gesture, confidence):
        """Process gesture detection with hold-to-type logic"""
        if confidence < self.confidence_threshold:
            # Reset timer if confidence drops
            self.hold_start = None
            self.last_detection = None
            return {
                'text': self.text,
                'mode': self.mode,
                'hold_progress': 0,
                'action': None,
                'success': False
            }
        
        current_time = time.time()
        
        # Use current gesture directly (no buffer delay)
        stable_gesture = gesture
        
        # Start or reset hold timer when gesture changes
        if stable_gesture != self.last_detection:
            self.last_detection = stable_gesture
            self.hold_start = current_time
            print(f"🔵 Timer started for '{stable_gesture}' at {current_time}")
        
        # Ensure hold_start is set (safety check)
        if self.hold_start is None:
            self.hold_start = current_time
            print(f"🟡 Timer initialized for '{stable_gesture}' at {current_time}")
        
        # Calculate hold progress
        hold_duration = current_time - self.hold_start
        hold_progress = min(hold_duration / self.hold_time, 1.0)
        
        print(f"⏱️ Gesture: {stable_gesture}, Duration: {hold_duration:.2f}s, Progress: {hold_progress:.0%}")
        
        action = None
        success = False
        
        # Check if hold time reached and gesture is not None
        if hold_duration >= self.hold_time and stable_gesture:
            action, success = self._process_gesture(stable_gesture)
            self.hold_start = current_time  # Reset for next detection
        
        return {
            'text': self.text,
            'mode': self.mode,
            'hold_progress': hold_progress,
            'action': action,
            'success': success
        }
    
    def _get_stable_gesture(self):
        """Get most common gesture in buffer"""
        if len(self.detection_buffer) < 1:
            return None
        
        from collections import Counter
        counts = Counter(self.detection_buffer)
        return counts.most_common(1)[0][0]
    
    def _process_gesture(self, gesture):
        """Process confirmed gesture"""
        if gesture == "nothing":
            return None, False
        
        # Mode switching
        if gesture == "ABC":
            self.mode = "LETTER"
            return "MODE_CHANGE", True
        elif gesture == "123":
            self.mode = "NUMBER"
            return "MODE_CHANGE", True
        
        # Special actions
        if gesture == "space":
            self.text += " "
            return "SPACE", True
        elif gesture == "del":
            if self.text:
                self.text = self.text[:-1]
            return "DELETE", True
        elif gesture == "SEND":
            return "SEND", True
        
        # Add letter or number based on mode
        if self.mode == "LETTER" and gesture.isalpha():
            self.text += gesture.upper()
            return "ADD", True
        elif self.mode == "NUMBER" and gesture.isdigit():
            self.text += gesture
            return "ADD", True
        
        return None, False
    
    def set_text(self, text):
        """Set text directly"""
        self.text = text
    
    def reset(self):
        """Reset typing engine"""
        self.text = ""
        self.last_detection = None
        self.hold_start = None
        self.detection_buffer.clear()


class QuickPhrasesManager:
    """Manage quick access phrases (0-9)"""
    
    def __init__(self):
        self.phrases_file = os.path.join(config.DATA_DIR, 'quick_phrases.json')
        self.phrases = self._load_phrases()
    
    def _load_phrases(self):
        """Load phrases from file"""
        if os.path.exists(self.phrases_file):
            with open(self.phrases_file, 'r') as f:
                return json.load(f)
        return self._get_default_phrases()
    
    def _get_default_phrases(self):
        """Get default phrases"""
        return {
            "0": "Hello, how are you?",
            "1": "Thank you very much",
            "2": "I need help",
            "3": "Please wait a moment",
            "4": "Good morning",
            "5": "Good afternoon",
            "6": "Good evening",
            "7": "I'm fine, thank you",
            "8": "See you later",
            "9": "Nice to meet you"
        }
    
    def save_phrases(self):
        """Save phrases to file"""
        os.makedirs(config.DATA_DIR, exist_ok=True)
        with open(self.phrases_file, 'w') as f:
            json.dump(self.phrases, f, indent=2)
    
    def get_all_phrases(self):
        """Get all phrases"""
        return self.phrases
    
    def set_phrase(self, number, phrase):
        """Set a specific phrase"""
        self.phrases[str(number)] = phrase
        self.save_phrases()


class ConversationHistory:
    """Track conversation history"""
    
    def __init__(self):
        self.history_file = os.path.join(config.DATA_DIR, 'conversation_history.json')
        self.history = self._load_history()
    
    def _load_history(self):
        """Load history from file"""
        if os.path.exists(self.history_file):
            with open(self.history_file, 'r') as f:
                return json.load(f)
        return []
    
    def add_message(self, message):
        """Add message to history"""
        entry = {
            'message': message,
            'timestamp': datetime.now().strftime('%Y-%m-%d %H:%M:%S')
        }
        self.history.append(entry)
        self._save_history()
    
    def _save_history(self):
        """Save history to file"""
        os.makedirs(config.DATA_DIR, exist_ok=True)
        with open(self.history_file, 'w') as f:
            json.dump(self.history[-100:], f, indent=2)  # Keep last 100
    
    def get_recent(self, n=20):
        """Get recent messages"""
        return self.history[-n:]


# ============================
# Video Processor
# ============================

class SignLanguageProcessor(VideoProcessorBase):
    """Process video frames for sign language detection"""
    
    def __init__(self):
        self.model = None
        self.class_names = None
        self.hands = None
        self.mp_hands = None
        self.mp_drawing = None
        self.last_prediction = None
        self.last_confidence = 0.0
        self.predictions_history = deque(maxlen=30)
        
        # Initialize MediaPipe
        self._initialize_mediapipe()
        
        # Load model
        self._load_model()
    
    def _initialize_mediapipe(self):
        """Initialize MediaPipe Hands"""
        self.mp_hands = mp.solutions.hands
        self.mp_drawing = mp.solutions.drawing_utils
        self.hands = self.mp_hands.Hands(
            static_image_mode=False,
            max_num_hands=1,
            min_detection_confidence=0.7,
            min_tracking_confidence=0.5
        )
    
    def _load_model(self):
        """Load TensorFlow model"""
        model_path = os.path.join(config.MODELS_DIR, 'sign_language_model_20251211_222834.h5')
        if os.path.exists(model_path):
            self.model = tf.keras.models.load_model(model_path)
            self.class_names = config.ALL_CLASSES
            print(f"✅ Model loaded successfully from {model_path}")
        else:
            print(f"❌ Model not found at {model_path}")
            raise FileNotFoundError(f"Model file not found: {model_path}")
    
    def recv(self, frame):
        """Process incoming video frame"""
        img = frame.to_ndarray(format="bgr24")
        
        # Flip for mirror effect
        img = cv2.flip(img, 1)
        
        # Process with MediaPipe
        rgb_img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
        results = self.hands.process(rgb_img)
        
        # Draw hand landmarks
        if results.multi_hand_landmarks:
            for hand_landmarks in results.multi_hand_landmarks:
                self.mp_drawing.draw_landmarks(
                    img, hand_landmarks, self.mp_hands.HAND_CONNECTIONS,
                    self.mp_drawing.DrawingSpec(color=(0, 255, 0), thickness=2, circle_radius=2),
                    self.mp_drawing.DrawingSpec(color=(255, 0, 0), thickness=2)
                )
            
            # Make prediction
            if self.model is not None:
                predicted_class, confidence = self._predict_sign(results.multi_hand_landmarks[0])
                
                if predicted_class:
                    self.last_prediction = predicted_class
                    self.last_confidence = confidence
                    self.predictions_history.append({
                        'gesture': predicted_class,
                        'confidence': confidence,
                        'timestamp': time.time()
                    })
                    
                    # Display prediction on frame
                    color = (0, 255, 0) if confidence > config.CONFIDENCE_THRESHOLD else (0, 165, 255)
                    cv2.putText(img, f"{predicted_class}: {confidence:.1%}", 
                               (10, 30), cv2.FONT_HERSHEY_SIMPLEX, 1, color, 2)
        else:
            cv2.putText(img, "No hand detected", (10, 30), 
                       cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 0, 255), 2)
        
        return av.VideoFrame.from_ndarray(img, format="bgr24")
    
    def _predict_sign(self, hand_landmarks):
        """Predict sign from hand landmarks"""
        # Extract landmarks
        landmarks = []
        for landmark in hand_landmarks.landmark:
            landmarks.extend([landmark.x, landmark.y, landmark.z])
        
        # Convert to numpy array
        landmarks_array = np.array(landmarks, dtype=np.float32)
        landmarks_array = np.expand_dims(landmarks_array, axis=0)
        
        # Predict
        predictions = self.model.predict(landmarks_array, verbose=0)[0]
        top_idx = np.argmax(predictions)
        confidence = predictions[top_idx]
        predicted_class = self.class_names[top_idx]
        
        return predicted_class, confidence


# ============================
# Streamlit UI
# ============================

def init_session_state():
    """Initialize session state variables"""
    if 'typing_engine' not in st.session_state:
        st.session_state.typing_engine = SmartTypingEngine()
    if 'phrases_manager' not in st.session_state:
        st.session_state.phrases_manager = QuickPhrasesManager()
    if 'history' not in st.session_state:
        st.session_state.history = ConversationHistory()
    if 'current_text' not in st.session_state:
        st.session_state.current_text = ""
    if 'tts_engine' not in st.session_state:
        st.session_state.tts_engine = pyttsx3.init()
    if 'processor' not in st.session_state:
        st.session_state.processor = SignLanguageProcessor()


def speak_text(text):
    """Speak text using TTS"""
    if text.strip():
        st.session_state.history.add_message(text)
        
        def speak():
            try:
                engine = pyttsx3.init()
                engine.say(text)
                engine.runAndWait()
            except Exception as e:
                print(f"TTS Error: {e}")
        
        threading.Thread(target=speak, daemon=True).start()
        return True
    return False


def get_word_suggestions(text):
    """Get word suggestions based on current text"""
    common_words = [
        "hello", "hi", "hey", "goodbye", "bye", "thanks", "thank", "you", 
        "please", "sorry", "excuse", "me", "welcome", "are", "is", "am",
        "what", "when", "where", "who", "why", "how", "good", "great",
        "fine", "okay", "bad", "help", "need", "want", "like", "love",
        "today", "tomorrow", "yesterday", "now", "later", "time", "water",
        "food", "drink", "eat", "home", "work", "school", "hospital",
        "call", "text", "message", "talk", "speak", "listen", "watch",
        "read", "write", "yes", "no", "maybe", "sure", "okay", "right",
        "wrong", "can", "could", "will", "would", "should", "have", "has"
    ]
    
    words = text.lower().split()
    if not words:
        return []
    
    last_word = words[-1] if words else ""
    suggestions = [w for w in common_words if w.startswith(last_word) and w != last_word][:3]
    
    return suggestions


def main():
    """Main Streamlit application"""
    
    # Page config
    st.set_page_config(
        page_title="Hand Sign Language Detection",
        page_icon="🤟",
        layout="wide",
        initial_sidebar_state="expanded"
    )
    
    # Initialize session state
    init_session_state()
    
    # Custom CSS
    st.markdown("""
        <style>
        .main-header {
            font-size: 3rem;
            font-weight: bold;
            text-align: center;
            background: linear-gradient(90deg, #667eea 0%, #764ba2 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            margin-bottom: 1rem;
        }
        .stButton>button {
            width: 100%;
            border-radius: 10px;
            height: 3em;
            font-weight: bold;
        }
        .metric-card {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            padding: 1rem;
            border-radius: 10px;
            color: white;
            text-align: center;
        }
        .suggestion-btn {
            background-color: #3498db;
            color: white;
            padding: 0.5rem;
            border-radius: 5px;
            margin: 0.2rem;
        }
        </style>
    """, unsafe_allow_html=True)
    
    # Header
    st.markdown('<h1 class="main-header">🤟 Hand Sign Language Detection</h1>', unsafe_allow_html=True)
    st.markdown("---")
    
    # Sidebar
    with st.sidebar:
        st.image("https://img.icons8.com/color/96/000000/sign-language.png", width=100)
        st.title("⚙️ Settings")
        
        # Mode indicator
        mode = st.session_state.typing_engine.mode
        mode_color = "🔤" if mode == "LETTER" else "🔢"
        st.info(f"**Current Mode:** {mode_color} {mode}")
        
        # Hold time setting
        hold_time = st.slider(
            "Hold Time (seconds)", 
            min_value=0.5, 
            max_value=3.0, 
            value=1.0, 
            step=0.1
        )
        st.session_state.typing_engine.hold_time = hold_time
        
        # Confidence threshold
        confidence_threshold = st.slider(
            "Confidence Threshold", 
            min_value=0.5, 
            max_value=0.95, 
            value=0.70, 
            step=0.05
        )
        st.session_state.typing_engine.confidence_threshold = confidence_threshold
        
        st.markdown("---")
        
        # Real-time detection status
        st.subheader("📊 Detection Status")
        if 'processor' in st.session_state and st.session_state.processor:
            if st.session_state.processor.last_prediction:
                conf = st.session_state.processor.last_confidence
                gesture = st.session_state.processor.last_prediction
                
                # Confidence meter
                st.metric("Gesture", gesture)
                st.metric("Confidence", f"{conf:.1%}")
                
                # Visual confidence indicator
                if conf >= confidence_threshold:
                    st.success("✅ High Confidence")
                elif conf >= 0.7:
                    st.warning("⚠️ Medium Confidence")
                else:
                    st.error("❌ Low Confidence")
            else:
                st.info("👋 No hand detected")
        
        st.markdown("---")
        
        # Navigation
        st.subheader("📑 Navigation")
        page = st.radio("Go to:", ["🎥 Live Detection", "📝 Quick Phrases", "💬 History", "ℹ️ Help"])
    
    # Main content based on page selection
    if page == "🎥 Live Detection":
        show_live_detection()
    elif page == "📝 Quick Phrases":
        show_quick_phrases()
    elif page == "💬 History":
        show_history()
    else:
        show_help()


def show_live_detection():
    """Show live detection page"""
    col1, col2 = st.columns([2, 1])
    
    with col1:
        st.subheader("📹 Live Camera Feed")
        
        # WebRTC configuration
        rtc_config = RTCConfiguration({"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]})
        
        # Video streamer
        webrtc_ctx = webrtc_streamer(
            key="sign-language-detection",
            video_processor_factory=SignLanguageProcessor,
            rtc_configuration=rtc_config,
            media_stream_constraints={"video": True, "audio": False},
            async_processing=True,
        )
        
        # Update session state processor reference
        if webrtc_ctx.video_processor:
            st.session_state.processor = webrtc_ctx.video_processor
        
        # Instructions
        with st.expander("📖 How to Use", expanded=False):
            st.markdown("""
            **Instructions:**
            1. **Allow camera access** when prompted
            2. **Show your hand** to the camera
            3. **Hold a gesture** for the specified hold time
            4. **Switch modes:** Use 'ABC' gesture for letters, '123' for numbers
            5. **Special gestures:**
               - `space` - Add space
               - `del` - Delete last character
               - `SEND` - Speak the message
            
            **Gestures Available:** A-Z, 0-9, space, del, ABC, 123, SEND, nothing
            """)
    
    with col2:
        st.subheader("💬 Message")
        
        # Text display and processing
        if webrtc_ctx.video_processor:
            processor = webrtc_ctx.video_processor
            if processor.last_prediction and processor.last_confidence > 0:
                # Process with typing engine
                result = st.session_state.typing_engine.process_detection(
                    processor.last_prediction, 
                    processor.last_confidence
                )
                
                # Update current text from typing engine
                st.session_state.current_text = result['text']
                
                # Show current detection
                confidence_color = "🟢" if processor.last_confidence >= st.session_state.typing_engine.confidence_threshold else "🟡"
                st.info(f"{confidence_color} Detected: **{processor.last_prediction}** ({processor.last_confidence:.1%})")
                
                # Show hold progress
                if result['hold_progress'] > 0 and result['hold_progress'] < 1.0:
                    st.progress(result['hold_progress'])
                    st.caption(f"Hold gesture to confirm: {result['hold_progress']:.0%}")
                
                # Show action feedback when gesture is confirmed
                if result['action'] and result['success']:
                    if result['action'] == 'ADD':
                        st.success(f"✅ Added: '{processor.last_prediction}' → Text now: '{result['text']}'")
                    elif result['action'] == 'DELETE':
                        st.success(f"✅ Deleted last character → Text now: '{result['text']}'")
                    elif result['action'] == 'SPACE':
                        st.success(f"✅ Added space → Text now: '{result['text']}'")
                    elif result['action'] == 'MODE_CHANGE':
                        st.success(f"✅ Mode changed to {result['mode']}")
                
                # Debug info (optional - can be removed later)
                with st.expander("🔍 Debug Info", expanded=False):
                    st.write(f"**Last Prediction:** {processor.last_prediction}")
                    st.write(f"**Confidence:** {processor.last_confidence:.2%}")
                    st.write(f"**Hold Progress:** {result['hold_progress']:.2%}")
                    st.write(f"**Typing Engine Text:** '{st.session_state.typing_engine.text}'")
                    st.write(f"**Session State Text:** '{st.session_state.current_text}'")
                    st.write(f"**Last Action:** {result['action']}")
                    st.write(f"**Action Success:** {result['success']}")
                    st.write(f"**Current Mode:** {result['mode']}")
        
        # Display the accumulated text in a large, prominent box
        st.markdown("### 📝 Detected Text:")
        st.markdown(f"""
        <div style="
            background-color: #1e1e1e; 
            padding: 20px; 
            border-radius: 10px; 
            border: 2px solid #667eea;
            min-height: 150px;
            font-size: 24px;
            color: #ffffff;
            font-family: monospace;
        ">
        {st.session_state.current_text if st.session_state.current_text else '<span style="color: #888;">Your detected message will appear here...</span>'}
        </div>
        """, unsafe_allow_html=True)
        
        # Word suggestions
        suggestions = get_word_suggestions(st.session_state.current_text)
        if suggestions:
            st.caption("💡 Suggestions:")
            cols = st.columns(len(suggestions))
            for i, (col, word) in enumerate(zip(cols, suggestions)):
                with col:
                    if st.button(word, key=f"suggest_{i}"):
                        words = st.session_state.current_text.split()
                        if words:
                            words[-1] = word
                            new_text = ' '.join(words)
                            st.session_state.typing_engine.set_text(new_text)
                            st.session_state.current_text = new_text
                            st.rerun()
        
        # Control buttons
        st.markdown("### 🎮 Controls")
        col_a, col_b = st.columns(2)
        
        with col_a:
            if st.button("🔊 Speak", type="primary"):
                if speak_text(st.session_state.current_text):
                    st.success("✅ Speaking...")
                else:
                    st.warning("⚠️ No text to speak")
            
            if st.button("🗑️ Clear"):
                st.session_state.typing_engine.reset()
                st.session_state.current_text = ""
                st.rerun()
        
        with col_b:
            if st.button("↶ Undo"):
                if st.session_state.current_text:
                    new_text = st.session_state.current_text[:-1]
                    st.session_state.typing_engine.set_text(new_text)
                    st.session_state.current_text = new_text
                    st.rerun()
            
            if st.button("💾 Save to History"):
                if st.session_state.current_text.strip():
                    st.session_state.history.add_message(st.session_state.current_text)
                    st.success("✅ Saved to history!")
        
        # Quick phrases
        st.markdown("### ⚡ Quick Phrases")
        phrases = st.session_state.phrases_manager.get_all_phrases()
        
        selected_phrase = st.selectbox(
            "Select a quick phrase:",
            options=[""] + [f"{num}: {text}" for num, text in sorted(phrases.items())],
            key="quick_phrase_select"
        )
        
        if selected_phrase and st.button("➕ Insert Phrase"):
            phrase_text = selected_phrase.split(': ', 1)[1]
            new_text = st.session_state.current_text + (' ' if st.session_state.current_text else '') + phrase_text
            st.session_state.typing_engine.set_text(new_text)
            st.session_state.current_text = new_text
            st.rerun()
        
        # Detection stats
        if webrtc_ctx.video_processor:
            processor = webrtc_ctx.video_processor
            st.markdown("### 📊 Detection Stats")
            
            if processor.last_prediction:
                col_x, col_y = st.columns(2)
                with col_x:
                    st.metric("Detected Gesture", processor.last_prediction)
                with col_y:
                    st.metric("Confidence", f"{processor.last_confidence:.1%}")


def show_quick_phrases():
    """Show quick phrases management page"""
    st.subheader("📝 Manage Quick Phrases")
    
    st.info("💡 Quick phrases (0-9) can be quickly inserted during conversations!")
    
    phrases = st.session_state.phrases_manager.get_all_phrases()
    
    # Edit phrases
    st.markdown("### Edit Phrases")
    
    updated_phrases = {}
    for num in sorted(phrases.keys(), key=int):
        col1, col2 = st.columns([1, 5])
        with col1:
            st.markdown(f"**{num}:**")
        with col2:
            updated_phrases[num] = st.text_input(
                f"Phrase {num}",
                value=phrases[num],
                key=f"phrase_{num}",
                label_visibility="collapsed"
            )
    
    # Save button
    if st.button("💾 Save All Phrases", type="primary"):
        for num, text in updated_phrases.items():
            st.session_state.phrases_manager.set_phrase(num, text)
        st.success("✅ Phrases saved successfully!")
        st.balloons()


def show_history():
    """Show conversation history page"""
    st.subheader("💬 Conversation History")
    
    history = st.session_state.history.get_recent(50)
    
    if not history:
        st.info("📭 No conversation history yet. Start detecting gestures!")
        return
    
    # Display history
    for i, entry in enumerate(reversed(history)):
        with st.container():
            col1, col2 = st.columns([4, 1])
            with col1:
                st.markdown(f"**{entry['timestamp']}**")
                st.text(entry['message'])
            with col2:
                if st.button("🔊", key=f"speak_hist_{i}"):
                    speak_text(entry['message'])
            st.markdown("---")
    
    # Clear history button
    if st.button("🗑️ Clear History", type="secondary"):
        st.session_state.history.history = []
        st.session_state.history._save_history()
        st.success("✅ History cleared!")
        st.rerun()


def show_help():
    """Show help page"""
    st.subheader("ℹ️ Help & Information")
    
    st.markdown("""
    ## 🤟 Welcome to Hand Sign Language Detection!
    
    This application uses AI and computer vision to detect hand sign language gestures in real-time.
    
    ### 🎯 Features:
    
    - **Real-time Detection:** Live camera feed with instant gesture recognition
    - **Smart Typing:** Hold-to-type system prevents accidental inputs
    - **Mode Switching:** Switch between letter (ABC) and number (123) modes
    - **Text-to-Speech:** Speak your messages aloud
    - **Quick Phrases:** Save and use frequently used phrases (0-9)
    - **Word Suggestions:** Smart word completion based on common words
    - **Conversation History:** Track all your messages
    - **High Accuracy:** 99.46% accuracy on trained gestures
    
    ### 📋 Supported Gestures:
    
    - **Letters:** A-Z (26 letters)
    - **Numbers:** 0-9 (10 digits)
    - **Special:**
      - `space` - Add space
      - `del` - Delete last character
      - `ABC` - Switch to letter mode
      - `123` - Switch to number mode
      - `SEND` - Speak the message
      - `nothing` - No gesture detected
    
    ### 🚀 How to Get Started:
    
    1. **Go to Live Detection** page
    2. **Allow camera access** when prompted
    3. **Show your hand** to the camera
    4. **Make a gesture** and hold it for the specified time
    5. **Watch your message** appear in the text area
    6. **Use controls** to speak, clear, or save your message
    
    ### ⚙️ Settings:
    
    - **Hold Time:** Adjust how long to hold a gesture (0.5-3 seconds)
    - **Confidence Threshold:** Set minimum confidence for detection (50-95%)
    
    ### 💡 Tips:
    
    - Ensure good lighting for better detection
    - Keep your hand centered in the camera frame
    - Practice holding gestures steadily
    - Use quick phrases for common messages
    - Adjust hold time if gestures register too quickly/slowly
    
    ### 📊 Model Information:
    
    - **Architecture:** Deep Neural Network (TensorFlow)
    - **Accuracy:** 99.46%
    - **Input:** 21 hand landmarks (63 features)
    - **Classes:** 39 gestures (A-Z, 0-9, special commands)
    - **Technology:** MediaPipe Hands + TensorFlow
    
    ### 🆘 Troubleshooting:
    
    **Camera not working?**
    - Check browser permissions
    - Ensure no other app is using the camera
    - Try refreshing the page
    
    **Gestures not detected?**
    - Check lighting conditions
    - Ensure hand is visible and centered
    - Adjust confidence threshold
    - Hold gestures longer
    
    **Low accuracy?**
    - Improve lighting
    - Keep hand steady
    - Practice standard ASL gestures
    - Increase hold time
    
    ### 👨‍💻 Technical Stack:
    
    - **Frontend:** Streamlit
    - **ML Framework:** TensorFlow
    - **Computer Vision:** MediaPipe, OpenCV
    - **Real-time Video:** WebRTC
    - **Text-to-Speech:** pyttsx3
    
    ---
    
    **Made with ❤️ using AI and Computer Vision**
    """)


if __name__ == "__main__":
    # Check for model
    if not os.path.exists(config.MODELS_DIR):
        st.error("❌ Models directory not found!")
        st.stop()
    
    models = [f for f in os.listdir(config.MODELS_DIR) if f.endswith('.h5')]
    if not models:
        st.error("❌ No trained model found! Please train a model first.")
        st.code("python train_model.py")
        st.stop()
    
    # Run app
    main()
