import os
import json
import google.generativeai as genai
from flask import Flask, request, jsonify

# --- Configuration ---
# PASTE YOUR GEMINI API KEY HERE
GEMINI_API_KEY = "AIzaSyBtjQcnwD_HkE9RuaXJTaLVZLwcpAx9OwQ" 

# Configure the Gemini API client
genai.configure(api_key=GEMINI_API_KEY)

# Create the Flask application instance
app = Flask(__name__)

# --- The Main Analysis Endpoint ---
@app.route('/analyze', methods=['POST'])
def analyze_report():
    """
    Receives medical report text, sends it to the Gemini API for analysis,
    and returns a structured JSON response.
    """
    # Get the report text from the incoming request from the Flutter app
    data = request.get_json()
    if not data or 'text' not in data:
        return jsonify({"error": "No text provided"}), 400

    report_text = data['text']

    # Set up the Gemini model with safety settings
    safety_settings = [
        {"category": "HARM_CATEGORY_HARASSMENT", "threshold": "BLOCK_NONE"},
        {"category": "HARM_CATEGORY_HATE_SPEECH", "threshold": "BLOCK_NONE"},
        {"category": "HARM_CATEGORY_SEXUALLY_EXPLICIT", "threshold": "BLOCK_NONE"},
        {"category": "HARM_CATEGORY_DANGEROUS_CONTENT", "threshold": "BLOCK_NONE"},
    ]
    model = genai.GenerativeModel('gemini-1.5-flash-latest', safety_settings=safety_settings)


    # Create the detailed prompt for the AI
    prompt = f"""
      Analyze the medical report text. Your response MUST be a valid JSON object.
      1.  Extract key-value pairs for each test. The key should be the test name (e.g., "Hemoglobin") and the value should be the numerical result.
      2.  Provide a simple, one-sentence summary.
      3.  Provide actionable, culturally relevant lifestyle suggestions for a person in Kochi, Kerala, India, for any abnormal results.
      4.  Generate 3 relevant questions for a doctor.
      
      Format the output as a JSON object with four keys: "structuredResults", "summary", "recommendations", and "doctorQuestions".
      "structuredResults" must be an array of objects, where each object has "testName" (string) and "value" (number) keys.

      Report Text:
      ---
      {report_text}
      ---
    """

    try:
        # Send the prompt to the Gemini API
        response = model.generate_content(prompt)
        
        # The clean_response removes potential markdown formatting from the AI's output
        clean_response = response.text.replace("```json", "").replace("```", "").strip()
        
        # NEW FIX: Add a try-except block to handle cases where the AI response is not valid JSON
        try:
            # Attempt to parse the cleaned response as JSON
            parsed_json = json.loads(clean_response)
            return jsonify(parsed_json)
        except json.JSONDecodeError:
            # If parsing fails, return an error and print the problematic response
            print(f"Failed to parse JSON from AI response: {clean_response}")
            return jsonify({"error": "AI returned an invalid format"}), 500

    except Exception as e:
        print(f"Error calling Gemini API: {e}")
        return jsonify({"error": "AI analysis failed"}), 500

# --- Health Check Endpoint ---
@app.route('/', methods=['GET'])
def health_check():
    """A simple endpoint to check if the server is running."""
    return "MediLingo Flask Backend is running!"

# --- Run the Server ---
if __name__ == '__main__':
    # Runs the server on your local network, accessible from other devices
    app.run(host='0.0.0.0', port=5001)