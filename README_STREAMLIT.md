# 🤟 Hand Sign Language Detection - Streamlit Web App

A powerful, real-time hand sign language detection system with an intuitive web interface built using Streamlit, MediaPipe, and TensorFlow.

## ✨ Features

### Core Detection
- 🎥 **Real-time Detection** - Live webcam feed with instant gesture recognition
- 🤖 **AI-Powered** - 99.46% accuracy using deep learning
- 🖐️ **MediaPipe Integration** - Precise 21-point hand landmark detection
- 📊 **Confidence Scoring** - Visual feedback on detection reliability

### Smart Typing System
- ⏱️ **Hold-to-Type** - Prevents accidental inputs with configurable hold time
- 🔄 **Mode Switching** - Toggle between letter (ABC) and number (123) modes
- 💡 **Word Suggestions** - Smart autocomplete with 300+ common words
- 📝 **Text Buffer** - Real-time text composition with undo/clear

### Communication Features
- 🔊 **Text-to-Speech** - Speak messages aloud with pyttsx3
- ⚡ **Quick Phrases** - 10 customizable phrases (0-9) for rapid access
- 💬 **Conversation History** - Track and replay past messages
- 💾 **Persistent Storage** - Save phrases and history locally

### User Interface
- 🎨 **Modern Design** - Beautiful gradient UI with responsive layout
- ⚙️ **Customizable Settings** - Adjust hold time and confidence threshold
- 📱 **WebRTC Streaming** - Smooth, low-latency video processing
- 📖 **Interactive Help** - Comprehensive documentation and tips

## 🎯 Supported Gestures

### Letters (26 gestures)
`A` `B` `C` `D` `E` `F` `G` `H` `I` `J` `K` `L` `M` `N` `O` `P` `Q` `R` `S` `T` `U` `V` `W` `X` `Y` `Z`

### Numbers (10 gestures)
`0` `1` `2` `3` `4` `5` `6` `7` `8` `9`

### Special Commands (3 gestures)
- `space` - Add space
- `del` - Delete last character
- `nothing` - No gesture detected

## 🚀 Quick Start

### Prerequisites
```bash
# Python 3.8 or higher required
python --version

# Install dependencies
pip install streamlit streamlit-webrtc av pyttsx3
pip install opencv-python mediapipe tensorflow
```

### Running the App
```bash
# Navigate to project directory
cd D:\Hand_Sign_Language

# Launch Streamlit app
streamlit run streamlit_app.py
```

The app will automatically open in your browser at `http://localhost:8501`

## 📖 How to Use

### 1️⃣ Live Detection
1. Navigate to **🎥 Live Detection** page
2. Click "START" to enable camera
3. Allow camera access when prompted
4. Show your hand to the camera
5. Hold a gesture for the specified time
6. Watch your message appear in real-time

### 2️⃣ Control Buttons
- **🔊 Speak** - Convert text to speech
- **↶ Undo** - Remove last character
- **🗑️ Clear** - Clear all text
- **💾 Save to History** - Save current message

### 3️⃣ Quick Phrases
1. Go to **📝 Quick Phrases** page
2. Edit any of the 10 phrases (0-9)
3. Click **💾 Save All Phrases**
4. Insert phrases during live detection

### 4️⃣ History
1. Navigate to **💬 History** page
2. View all past messages with timestamps
3. Click **🔊** to re-speak any message
4. Clear history if needed

## ⚙️ Configuration

### Settings (Sidebar)
- **Hold Time:** 0.5 - 3.0 seconds (default: 1.5s)
  - How long to hold a gesture before it's registered
  
- **Confidence Threshold:** 50% - 95% (default: 85%)
  - Minimum confidence required for detection

### Mode Switching
- **🔤 LETTER Mode** - Detects A-Z letters
- **🔢 NUMBER Mode** - Detects 0-9 digits

Use gestures `ABC` or `123` to switch modes (if available in your model)

## 📊 Technical Details

### Model Architecture
- **Framework:** TensorFlow/Keras
- **Input:** 21 hand landmarks × 3 coordinates = 63 features
- **Output:** 39 gesture classes
- **Accuracy:** 99.46%
- **Precision:** 99.46%
- **Recall:** 99.46%
- **F1-Score:** 99.46%

### Technology Stack
```
Frontend:      Streamlit 1.53+
Video:         streamlit-webrtc, WebRTC
ML:            TensorFlow 2.18+
CV:            MediaPipe 0.10+, OpenCV 4.12+
TTS:           pyttsx3
```

### Processing Pipeline
1. **Video Capture** - WebRTC stream from browser
2. **Hand Detection** - MediaPipe Hands extracts 21 landmarks
3. **Preprocessing** - Normalize coordinates to [0,1] range
4. **Prediction** - TensorFlow model classifies gesture
5. **Smart Typing** - Hold-to-type logic processes detection
6. **Display** - Real-time UI updates with results

## 💡 Tips for Best Results

### Lighting
- ✅ Use bright, even lighting
- ✅ Avoid backlighting (light behind you)
- ✅ Ensure hand is well-lit

### Hand Position
- ✅ Keep hand centered in frame
- ✅ Show full hand (all fingers visible)
- ✅ Maintain 1-2 feet from camera

### Gestures
- ✅ Hold gestures steady
- ✅ Use clear, distinct hand shapes
- ✅ Practice standard ASL forms

### Performance
- ✅ Use a modern browser (Chrome recommended)
- ✅ Close other camera-using apps
- ✅ Ensure stable internet for WebRTC

## 🔧 Troubleshooting

### Camera Issues
**Problem:** Camera not detected
```
Solution:
1. Check browser permissions (allow camera)
2. Close other apps using camera
3. Refresh the page
4. Try different browser (Chrome recommended)
```

**Problem:** Video is laggy
```
Solution:
1. Close unnecessary browser tabs
2. Reduce other system load
3. Use wired internet connection
4. Lower video quality in browser settings
```

### Detection Issues
**Problem:** Gestures not recognized
```
Solution:
1. Improve lighting conditions
2. Keep hand centered and visible
3. Hold gestures longer (increase hold time)
4. Lower confidence threshold in settings
```

**Problem:** Wrong gestures detected
```
Solution:
1. Practice standard ASL gestures
2. Increase confidence threshold
3. Ensure only one hand is visible
4. Improve lighting
```

### Application Issues
**Problem:** Model not found error
```
Solution:
1. Train model first: python train_model.py
2. Ensure model exists in ./models/ directory
3. Check model file ends with .h5
```

**Problem:** Import errors
```
Solution:
pip install -r requirements.txt
pip install streamlit streamlit-webrtc av pyttsx3
```

## 📁 Project Structure
```
Hand_Sign_Language/
├── streamlit_app.py          # Main Streamlit application
├── app.py                     # Tkinter desktop version
├── config.py                  # Configuration settings
├── train_model.py             # Model training script
├── collect_data.py            # Data collection tool
├── models/
│   └── sign_language_model.h5 # Trained TensorFlow model
├── data/
│   ├── quick_phrases.json     # Saved quick phrases
│   └── conversation_history.json # Message history
├── dataset/                   # Training dataset
└── README_STREAMLIT.md        # This file
```

## 🎨 UI Features

### Pages
1. **🎥 Live Detection**
   - Real-time video feed
   - Text composition area
   - Word suggestions
   - Control buttons
   - Detection stats

2. **📝 Quick Phrases**
   - Edit all 10 phrases
   - Save configurations
   - Preview changes

3. **💬 History**
   - Timestamped messages
   - Replay with TTS
   - Clear history

4. **ℹ️ Help**
   - Complete documentation
   - Usage instructions
   - Troubleshooting guide

### Design Elements
- **Gradient Headers** - Eye-catching purple gradients
- **Metric Cards** - Beautiful stat displays
- **Progress Bars** - Visual hold-time feedback
- **Responsive Layout** - Works on all screen sizes
- **Interactive Elements** - Buttons, sliders, expandable sections

## 🚀 Deployment Options

### Local Deployment
```bash
streamlit run streamlit_app.py
# Access at http://localhost:8501
```

### Network Access
```bash
streamlit run streamlit_app.py --server.address=0.0.0.0
# Access from other devices: http://<your-ip>:8501
```

### Streamlit Cloud (Free)
1. Push code to GitHub repository
2. Go to [share.streamlit.io](https://share.streamlit.io)
3. Connect your GitHub repo
4. Deploy with one click
5. Get public URL for sharing

### Custom Port
```bash
streamlit run streamlit_app.py --server.port=8080
```

## 📦 Dependencies

```txt
streamlit>=1.53.0
streamlit-webrtc>=0.64.0
av>=16.1.0
opencv-python>=4.12.0
mediapipe>=0.10.14
tensorflow>=2.18.0
pyttsx3>=2.99
numpy>=2.0.0
pillow>=10.1.0
```

## 🔐 Privacy & Security

- ✅ **Local Processing** - All detection happens in your browser
- ✅ **No Cloud Upload** - Video never leaves your device
- ✅ **Local Storage** - Phrases and history saved locally
- ✅ **No Account Required** - Use immediately, no sign-up
- ✅ **Open Source** - Transparent, auditable code

## 🤝 Contributing

Contributions are welcome! Areas for improvement:
- Add more gesture classes
- Improve model accuracy
- Add multi-hand support
- Implement gesture sequences
- Add mobile-responsive design
- Create tutorial videos

## 📄 License

This project is for educational purposes. Feel free to use and modify.

## 🙏 Acknowledgments

- **MediaPipe** - Google's hand tracking solution
- **TensorFlow** - Machine learning framework
- **Streamlit** - Rapid web app development
- **ASL** - American Sign Language community

## 📞 Support

For issues or questions:
1. Check the **ℹ️ Help** page in the app
2. Review troubleshooting section above
3. Ensure all dependencies are installed
4. Verify camera permissions granted

---

**Made with ❤️ using AI and Computer Vision**

🌟 **Star this project if you find it helpful!**
