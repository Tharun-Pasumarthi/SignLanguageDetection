"""
Convert TensorFlow .h5 model to TFLite for mobile deployment
"""

import tensorflow as tf
import numpy as np
import os

def convert_model_to_tflite():
    """Convert the trained model to TFLite format for mobile"""
    
    model_path = 'models/sign_language_landmark_best.h5'
    output_path = 'models/sign_language_model.tflite'
    
    print("🔄 Converting TensorFlow model to TFLite...")
    print(f"📂 Input: {model_path}")
    print(f"📂 Output: {output_path}")
    
    # Check if model exists
    if not os.path.exists(model_path):
        print(f"❌ Error: Model not found at {model_path}")
        print("   Please train the model first using: python train_model.py")
        return False
    
    try:
        # Load the Keras model
        print("\n1️⃣ Loading Keras model...")
        model = tf.keras.models.load_model(model_path)
        print(f"   ✅ Model loaded successfully")
        print(f"   📊 Input shape: {model.input_shape}")
        print(f"   📊 Output shape: {model.output_shape}")
        
        # Convert to TFLite
        print("\n2️⃣ Converting to TFLite format...")
        converter = tf.lite.TFLiteConverter.from_keras_model(model)
        
        # Optimization options for mobile
        print("   ⚙️ Applying optimizations for mobile...")
        converter.optimizations = [tf.lite.Optimize.DEFAULT]
        
        # Convert
        tflite_model = converter.convert()
        
        # Save the model
        print("\n3️⃣ Saving TFLite model...")
        os.makedirs('models', exist_ok=True)
        with open(output_path, 'wb') as f:
            f.write(tflite_model)
        
        # Get file sizes
        original_size = os.path.getsize(model_path) / (1024 * 1024)  # MB
        tflite_size = os.path.getsize(output_path) / (1024 * 1024)   # MB
        
        print(f"\n✅ Conversion successful!")
        print(f"   📦 Original model: {original_size:.2f} MB")
        print(f"   📦 TFLite model: {tflite_size:.2f} MB")
        print(f"   💾 Compression: {((original_size - tflite_size) / original_size * 100):.1f}% smaller")
        
        # Verify the converted model
        print("\n4️⃣ Verifying TFLite model...")
        interpreter = tf.lite.Interpreter(model_path=output_path)
        interpreter.allocate_tensors()
        
        input_details = interpreter.get_input_details()
        output_details = interpreter.get_output_details()
        
        print(f"   ✅ Model verified successfully")
        print(f"   📊 Input: {input_details[0]['shape']}, dtype: {input_details[0]['dtype']}")
        print(f"   📊 Output: {output_details[0]['shape']}, dtype: {output_details[0]['dtype']}")
        
        # Test inference
        print("\n5️⃣ Testing inference...")
        test_input = np.random.randn(1, 63).astype(np.float32)
        interpreter.set_tensor(input_details[0]['index'], test_input)
        interpreter.invoke()
        test_output = interpreter.get_tensor(output_details[0]['index'])
        print(f"   ✅ Test inference successful")
        print(f"   📊 Output shape: {test_output.shape}")
        
        print("\n" + "="*60)
        print("🎉 MODEL READY FOR MOBILE DEPLOYMENT!")
        print("="*60)
        print(f"\n📋 Next steps:")
        print(f"   1. Copy model to Flutter app:")
        print(f"      Copy-Item {output_path} mobile\\handtalk\\assets\\models\\")
        print(f"   2. Run the Flutter app:")
        print(f"      cd mobile\\handtalk")
        print(f"      flutter run")
        
        return True
        
    except Exception as e:
        print(f"\n❌ Error during conversion: {e}")
        import traceback
        traceback.print_exc()
        return False

if __name__ == "__main__":
    print("="*60)
    print("TensorFlow → TFLite Model Converter")
    print("="*60)
    convert_model_to_tflite()
