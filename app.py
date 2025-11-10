import os
import subprocess
import uuid
from flask import Flask, render_template, request, send_from_directory, abort, jsonify, send_file

app = Flask(__name__)
GENERATED_FILES_DIR = 'generated_files'

if not os.path.exists(GENERATED_FILES_DIR):
    os.makedirs(GENERATED_FILES_DIR)

def run_openscad(form_data, output_path):
    """A helper function to run the OpenSCAD generation process."""
    params_to_inject = [
        f"window_width = {form_data['window_width']};",
        f"window_height = {form_data['window_height']};",
        f"tilt_angle = {form_data['tilt_angle']};",
        f"frame_thickness = {form_data['frame_thickness']};",
        f"foam_depth = {form_data['foam_depth']};",
        f"hose_diameter = {form_data.get('hose_diameter', 100)};",
        f"hose_side = \"{form_data['hose_side']}\";",
        f"hose_position_x_percent = {form_data['hose_position_x_percent']};",
        f"hose_position_y_percent = {form_data['hose_position_y_percent']};",
        f"vent_shape = \"{form_data['vent_shape']}\";",
        f"hose_width = {form_data.get('hose_width', 150)};",
        f"hose_height = {form_data.get('hose_height', 80)};",
        # New parameter for individual part viewing
        f"part_to_render = \"{form_data.get('part_to_render', 'left')}\";"
    ]

    with open('parametric_model.scad', 'r') as f:
        lines = f.readlines()

    start_marker, end_marker = "// --- User Configurable Parameters ---", "// --- End of Parameters ---"
    start_index, end_index = -1, -1
    for i, line in enumerate(lines):
        if start_marker in line: start_index = i
        if end_marker in line: end_index = i; break
    
    if start_index == -1 or end_index == -1:
        raise ValueError("Template file is missing parameter markers.")

    new_scad_content_lines = lines[:start_index + 1] + [p + '\n' for p in params_to_inject] + lines[end_index:]
    
    unique_id = str(uuid.uuid4())
    scad_filepath = os.path.join(GENERATED_FILES_DIR, f'{unique_id}.scad')
    
    with open(scad_filepath, 'w') as f:
        f.write("".join(new_scad_content_lines))

    command = ['openscad', '-o', output_path, scad_filepath]
    subprocess.run(command, check=True, timeout=60)
    
    # Clean up the temp .scad file
    os.remove(scad_filepath)

@app.route('/')
def index():
    return render_template('index.html')

@app.route('/preview', methods=['POST'])
def preview_model():
    """Generates the STL and returns it directly for the live viewer."""
    try:
        stl_filename = f'{uuid.uuid4()}.stl'
        stl_filepath = os.path.join(GENERATED_FILES_DIR, stl_filename)
        run_openscad(request.form, stl_filepath)
        
        response = send_file(stl_filepath, mimetype='model/stl')
        # Clean up the temp .stl file after sending it
        # The 'response.call_on_close' ensures this runs after the file is sent.
        @response.call_on_close
        def cleanup():
            os.remove(stl_filepath)
        return response

    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route('/generate', methods=['POST'])
def generate_model():
    """Generates the STL and serves it as a file download."""
    try:
        stl_filename = f'window_vent_model.stl' # A more user-friendly name
        stl_filepath = os.path.join(GENERATED_FILES_DIR, stl_filename)
        run_openscad(request.form, stl_filepath)
        
        return send_from_directory(
            GENERATED_FILES_DIR, stl_filename, as_attachment=True
        )
    except Exception as e:
        return f"An unexpected server error occurred: {e}", 500

if __name__ == '__main__':
    app.run(debug=True)