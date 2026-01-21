"""
Model Evaluation Script with Advanced Metrics
Generates: Confusion Matrix, Precision, Recall, F1-Score, Accuracy, Classification Report
"""

import os
import numpy as np
import pickle
import tensorflow as tf
from sklearn.metrics import (
    confusion_matrix, 
    classification_report, 
    accuracy_score,
    precision_score, 
    recall_score, 
    f1_score,
    precision_recall_fscore_support
)
import matplotlib.pyplot as plt
import seaborn as sns
import pandas as pd
from datetime import datetime
import config

class ModelEvaluator:
    """Comprehensive model evaluation with detailed metrics"""
    
    def __init__(self, model_path=None):
        """
        Initialize evaluator
        
        Args:
            model_path: Path to trained model (default: best model)
        """
        if model_path is None:
            model_path = os.path.join(config.MODELS_DIR, 'sign_language_landmark_best.h5')
        
        self.model_path = model_path
        self.model = None
        self.class_names = None
        self.X_test = None
        self.y_test = None
        self.y_pred = None
        self.y_pred_proba = None
        
        # Create output directory
        self.output_dir = os.path.join(config.LOGS_DIR, 'evaluation_results')
        os.makedirs(self.output_dir, exist_ok=True)
    
    def load_model(self):
        """Load the trained model"""
        print("\n📂 Loading model...")
        print(f"   Model path: {self.model_path}")
        
        if not os.path.exists(self.model_path):
            raise FileNotFoundError(f"Model not found: {self.model_path}")
        
        self.model = tf.keras.models.load_model(self.model_path)
        print("✅ Model loaded successfully!")
        
        return self.model
    
    def load_test_data(self):
        """Load test dataset"""
        print("\n📂 Loading test data...")
        
        data_dir = config.PROCESSED_DATA_DIR
        
        self.X_test = np.load(os.path.join(data_dir, 'X_test.npy'))
        self.y_test = np.load(os.path.join(data_dir, 'y_test.npy'))
        
        with open(os.path.join(data_dir, 'class_names.pkl'), 'rb') as f:
            self.class_names = pickle.load(f)
        
        print(f"✅ Test data loaded successfully!")
        print(f"   Test samples: {len(self.X_test)}")
        print(f"   Number of classes: {len(self.class_names)}")
        print(f"   Classes: {list(self.class_names)}")
        
        return self.X_test, self.y_test
    
    def predict(self):
        """Generate predictions on test set"""
        print("\n🔮 Generating predictions...")
        
        # Get probability predictions
        self.y_pred_proba = self.model.predict(self.X_test, verbose=1)
        
        # Get class predictions
        self.y_pred = np.argmax(self.y_pred_proba, axis=1)
        
        print(f"✅ Predictions generated!")
        print(f"   Predictions shape: {self.y_pred.shape}")
        
        return self.y_pred
    
    def calculate_metrics(self):
        """Calculate all evaluation metrics"""
        print("\n📊 Calculating metrics...")
        print("="*70)
        
        # Overall accuracy
        accuracy = accuracy_score(self.y_test, self.y_pred)
        
        # Precision, Recall, F1 (macro average - treats all classes equally)
        precision_macro = precision_score(self.y_test, self.y_pred, average='macro')
        recall_macro = recall_score(self.y_test, self.y_pred, average='macro')
        f1_macro = f1_score(self.y_test, self.y_pred, average='macro')
        
        # Precision, Recall, F1 (weighted average - accounts for class imbalance)
        precision_weighted = precision_score(self.y_test, self.y_pred, average='weighted')
        recall_weighted = recall_score(self.y_test, self.y_pred, average='weighted')
        f1_weighted = f1_score(self.y_test, self.y_pred, average='weighted')
        
        # Per-class metrics
        precision_per_class, recall_per_class, f1_per_class, support = precision_recall_fscore_support(
            self.y_test, self.y_pred, labels=range(len(self.class_names))
        )
        
        metrics = {
            'accuracy': accuracy,
            'precision_macro': precision_macro,
            'recall_macro': recall_macro,
            'f1_macro': f1_macro,
            'precision_weighted': precision_weighted,
            'recall_weighted': recall_weighted,
            'f1_weighted': f1_weighted,
            'precision_per_class': precision_per_class,
            'recall_per_class': recall_per_class,
            'f1_per_class': f1_per_class,
            'support': support
        }
        
        self.print_metrics_summary(metrics)
        
        return metrics
    
    def print_metrics_summary(self, metrics):
        """Print metrics in a formatted way"""
        print("\n" + "="*70)
        print("OVERALL METRICS SUMMARY")
        print("="*70)
        print(f"Accuracy:              {metrics['accuracy']:.4f} ({metrics['accuracy']*100:.2f}%)")
        print("\n--- Macro Average (Treats all classes equally) ---")
        print(f"Precision (Macro):     {metrics['precision_macro']:.4f} ({metrics['precision_macro']*100:.2f}%)")
        print(f"Recall (Macro):        {metrics['recall_macro']:.4f} ({metrics['recall_macro']*100:.2f}%)")
        print(f"F1-Score (Macro):      {metrics['f1_macro']:.4f} ({metrics['f1_macro']*100:.2f}%)")
        print("\n--- Weighted Average (Accounts for class imbalance) ---")
        print(f"Precision (Weighted):  {metrics['precision_weighted']:.4f} ({metrics['precision_weighted']*100:.2f}%)")
        print(f"Recall (Weighted):     {metrics['recall_weighted']:.4f} ({metrics['recall_weighted']*100:.2f}%)")
        print(f"F1-Score (Weighted):   {metrics['f1_weighted']:.4f} ({metrics['f1_weighted']*100:.2f}%)")
        print("="*70)
    
    def generate_confusion_matrix(self, save_path=None, figsize=(20, 18)):
        """Generate and plot confusion matrix"""
        print("\n📈 Generating confusion matrix...")
        
        # Calculate confusion matrix
        cm = confusion_matrix(self.y_test, self.y_pred)
        
        # Create figure
        fig, ax = plt.subplots(figsize=figsize)
        
        # Plot heatmap
        sns.heatmap(
            cm, 
            annot=True, 
            fmt='d', 
            cmap='Blues',
            xticklabels=self.class_names,
            yticklabels=self.class_names,
            cbar_kws={'label': 'Count'},
            ax=ax
        )
        
        ax.set_title('Confusion Matrix - Sign Language Detection', fontsize=16, fontweight='bold')
        ax.set_xlabel('Predicted Label', fontsize=12)
        ax.set_ylabel('True Label', fontsize=12)
        
        plt.xticks(rotation=45, ha='right')
        plt.yticks(rotation=0)
        plt.tight_layout()
        
        if save_path is None:
            save_path = os.path.join(self.output_dir, 'confusion_matrix.png')
        
        plt.savefig(save_path, dpi=300, bbox_inches='tight')
        print(f"✅ Confusion matrix saved to: {save_path}")
        
        plt.show()
        
        return cm
    
    def generate_normalized_confusion_matrix(self, save_path=None, figsize=(20, 18)):
        """Generate normalized confusion matrix (percentages)"""
        print("\n📈 Generating normalized confusion matrix...")
        
        # Calculate confusion matrix
        cm = confusion_matrix(self.y_test, self.y_pred)
        
        # Normalize (show percentages)
        cm_normalized = cm.astype('float') / cm.sum(axis=1)[:, np.newaxis]
        
        # Create figure
        fig, ax = plt.subplots(figsize=figsize)
        
        # Plot heatmap
        sns.heatmap(
            cm_normalized, 
            annot=True, 
            fmt='.2%', 
            cmap='RdYlGn',
            xticklabels=self.class_names,
            yticklabels=self.class_names,
            cbar_kws={'label': 'Percentage'},
            vmin=0,
            vmax=1,
            ax=ax
        )
        
        ax.set_title('Normalized Confusion Matrix (%) - Sign Language Detection', fontsize=16, fontweight='bold')
        ax.set_xlabel('Predicted Label', fontsize=12)
        ax.set_ylabel('True Label', fontsize=12)
        
        plt.xticks(rotation=45, ha='right')
        plt.yticks(rotation=0)
        plt.tight_layout()
        
        if save_path is None:
            save_path = os.path.join(self.output_dir, 'confusion_matrix_normalized.png')
        
        plt.savefig(save_path, dpi=300, bbox_inches='tight')
        print(f"✅ Normalized confusion matrix saved to: {save_path}")
        
        plt.show()
        
        return cm_normalized
    
    def generate_classification_report(self, save_path=None):
        """Generate detailed classification report"""
        print("\n📋 Generating classification report...")
        
        # Generate report
        report_dict = classification_report(
            self.y_test, 
            self.y_pred, 
            target_names=self.class_names,
            output_dict=True
        )
        
        # Convert to DataFrame
        df_report = pd.DataFrame(report_dict).transpose()
        
        # Print report
        print("\n" + "="*70)
        print("CLASSIFICATION REPORT (Per-Class Metrics)")
        print("="*70)
        print(df_report.to_string())
        print("="*70)
        
        # Save to CSV
        if save_path is None:
            save_path = os.path.join(self.output_dir, 'classification_report.csv')
        
        df_report.to_csv(save_path)
        print(f"\n✅ Classification report saved to: {save_path}")
        
        return df_report
    
    def plot_per_class_metrics(self, metrics, save_path=None):
        """Plot precision, recall, F1-score per class"""
        print("\n📊 Plotting per-class metrics...")
        
        # Create DataFrame
        df_metrics = pd.DataFrame({
            'Class': self.class_names,
            'Precision': metrics['precision_per_class'],
            'Recall': metrics['recall_per_class'],
            'F1-Score': metrics['f1_per_class'],
            'Support': metrics['support']
        })
        
        # Sort by F1-score (descending)
        df_metrics = df_metrics.sort_values('F1-Score', ascending=False)
        
        # Create figure with subplots
        fig, axes = plt.subplots(2, 2, figsize=(20, 12))
        
        # Precision bar chart
        axes[0, 0].barh(df_metrics['Class'], df_metrics['Precision'], color='skyblue')
        axes[0, 0].set_xlabel('Precision', fontsize=12)
        axes[0, 0].set_title('Precision per Class', fontsize=14, fontweight='bold')
        axes[0, 0].set_xlim(0, 1)
        axes[0, 0].grid(axis='x', alpha=0.3)
        
        # Recall bar chart
        axes[0, 1].barh(df_metrics['Class'], df_metrics['Recall'], color='lightcoral')
        axes[0, 1].set_xlabel('Recall', fontsize=12)
        axes[0, 1].set_title('Recall per Class', fontsize=14, fontweight='bold')
        axes[0, 1].set_xlim(0, 1)
        axes[0, 1].grid(axis='x', alpha=0.3)
        
        # F1-Score bar chart
        axes[1, 0].barh(df_metrics['Class'], df_metrics['F1-Score'], color='lightgreen')
        axes[1, 0].set_xlabel('F1-Score', fontsize=12)
        axes[1, 0].set_title('F1-Score per Class', fontsize=14, fontweight='bold')
        axes[1, 0].set_xlim(0, 1)
        axes[1, 0].grid(axis='x', alpha=0.3)
        
        # Support bar chart
        axes[1, 1].barh(df_metrics['Class'], df_metrics['Support'], color='orange')
        axes[1, 1].set_xlabel('Number of Samples', fontsize=12)
        axes[1, 1].set_title('Support per Class', fontsize=14, fontweight='bold')
        axes[1, 1].grid(axis='x', alpha=0.3)
        
        plt.tight_layout()
        
        if save_path is None:
            save_path = os.path.join(self.output_dir, 'per_class_metrics.png')
        
        plt.savefig(save_path, dpi=300, bbox_inches='tight')
        print(f"✅ Per-class metrics plot saved to: {save_path}")
        
        plt.show()
        
        return df_metrics
    
    def find_misclassifications(self, top_n=10):
        """Find most common misclassifications"""
        print(f"\n🔍 Finding top {top_n} misclassifications...")
        
        # Get confusion matrix
        cm = confusion_matrix(self.y_test, self.y_pred)
        
        # Find misclassifications (off-diagonal elements)
        misclass = []
        for i in range(len(self.class_names)):
            for j in range(len(self.class_names)):
                if i != j and cm[i, j] > 0:
                    misclass.append({
                        'True': self.class_names[i],
                        'Predicted': self.class_names[j],
                        'Count': cm[i, j]
                    })
        
        # Sort by count
        misclass = sorted(misclass, key=lambda x: x['Count'], reverse=True)[:top_n]
        
        # Create DataFrame
        df_misclass = pd.DataFrame(misclass)
        
        print("\n" + "="*70)
        print(f"TOP {top_n} MISCLASSIFICATIONS")
        print("="*70)
        print(df_misclass.to_string(index=False))
        print("="*70)
        
        # Save to CSV
        save_path = os.path.join(self.output_dir, 'misclassifications.csv')
        df_misclass.to_csv(save_path, index=False)
        print(f"\n✅ Misclassifications saved to: {save_path}")
        
        return df_misclass
    
    def generate_metrics_summary_report(self, metrics):
        """Generate a comprehensive summary report"""
        print("\n📄 Generating summary report...")
        
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        
        report = f"""
{'='*70}
SIGN LANGUAGE DETECTION MODEL - EVALUATION REPORT
{'='*70}
Generated: {timestamp}
Model: {self.model_path}
Test Samples: {len(self.y_test)}
Number of Classes: {len(self.class_names)}

{'='*70}
OVERALL PERFORMANCE METRICS
{'='*70}
Accuracy:              {metrics['accuracy']:.4f} ({metrics['accuracy']*100:.2f}%)

Macro Average (Treats all classes equally):
  Precision:           {metrics['precision_macro']:.4f} ({metrics['precision_macro']*100:.2f}%)
  Recall:              {metrics['recall_macro']:.4f} ({metrics['recall_macro']*100:.2f}%)
  F1-Score:            {metrics['f1_macro']:.4f} ({metrics['f1_macro']*100:.2f}%)

Weighted Average (Accounts for class imbalance):
  Precision:           {metrics['precision_weighted']:.4f} ({metrics['precision_weighted']*100:.2f}%)
  Recall:              {metrics['recall_weighted']:.4f} ({metrics['recall_weighted']*100:.2f}%)
  F1-Score:            {metrics['f1_weighted']:.4f} ({metrics['f1_weighted']*100:.2f}%)

{'='*70}
INTERPRETATION
{'='*70}
Accuracy:   Overall correctness of predictions
Precision:  How many predicted positives are actually positive (fewer false positives)
Recall:     How many actual positives are correctly identified (fewer false negatives)
F1-Score:   Harmonic mean of precision and recall (balanced measure)

{'='*70}
FILES GENERATED
{'='*70}
1. confusion_matrix.png              - Visual confusion matrix (counts)
2. confusion_matrix_normalized.png   - Normalized confusion matrix (percentages)
3. classification_report.csv         - Detailed per-class metrics
4. per_class_metrics.png            - Bar charts for each metric
5. misclassifications.csv           - Most common errors
6. evaluation_summary.txt           - This report

All files saved to: {self.output_dir}
{'='*70}
"""
        
        # Save report
        report_path = os.path.join(self.output_dir, 'evaluation_summary.txt')
        with open(report_path, 'w') as f:
            f.write(report)
        
        print(report)
        print(f"\n✅ Summary report saved to: {report_path}")
        
        return report
    
    def run_full_evaluation(self):
        """Run complete evaluation pipeline"""
        print("\n" + "="*70)
        print("COMPREHENSIVE MODEL EVALUATION")
        print("="*70)
        
        # Load model and data
        self.load_model()
        self.load_test_data()
        
        # Generate predictions
        self.predict()
        
        # Calculate metrics
        metrics = self.calculate_metrics()
        
        # Generate visualizations
        self.generate_confusion_matrix()
        self.generate_normalized_confusion_matrix()
        
        # Generate reports
        self.generate_classification_report()
        df_metrics = self.plot_per_class_metrics(metrics)
        self.find_misclassifications()
        self.generate_metrics_summary_report(metrics)
        
        print("\n" + "="*70)
        print("✅ EVALUATION COMPLETE!")
        print("="*70)
        print(f"\n📁 All results saved to: {self.output_dir}")
        print("\nGenerated files:")
        print("  1. confusion_matrix.png")
        print("  2. confusion_matrix_normalized.png")
        print("  3. classification_report.csv")
        print("  4. per_class_metrics.png")
        print("  5. misclassifications.csv")
        print("  6. evaluation_summary.txt")
        print("="*70)
        
        return metrics

def main():
    """Main evaluation function"""
    evaluator = ModelEvaluator()
    metrics = evaluator.run_full_evaluation()
    
    return metrics

if __name__ == "__main__":
    main()
