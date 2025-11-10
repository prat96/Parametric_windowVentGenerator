import os
import subprocess
import uuid
import math
import zipfile
import shutil
from flask import Flask, render_template, request, send_from_directory, jsonify, send_file, after_this_request
import waitress
import socket

app = Flask(__name__)
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
GENERATED_FILES_DIR = os.path.join(BASE_DIR, 'generated_files')

if not os.path.exists(GENERATED_FILES_DIR):
    os.makedirs(GENERATED_FILES_DIR)

def render_openscad_part(form_data, part_name, session_dir, slice_index=0, num_pieces=1):
    """A unified function for generating one STL file. Defaults to a single slice."""
    params = [ f"window_width = {form_data['window_width']};", f"window_height = {form_data['window_height']};",
        f"tilt_angle = {form_data['tilt_angle']};", f"frame_thickness = {form_data['frame_thickness']};",
        f"foam_depth = {form_data['foam_depth']};", f"hose_diameter = {form_data.get('hose_diameter', 100)};",
        f"hose_side = \"{form_data['hose_side']}\";", f"hose_position_x_percent = {form_data['hose_position_x_percent']};",
        f"hose_position_y_percent = {form_data['hose_position_y_percent']};", f"vent_shape = \"{form_data['vent_shape']}\";",
        f"hose_width = {form_data.get('hose_width', 150)};", f"hose_height = {form_data.get('hose_height', 80)};",
        f"part_to_render = \"{part_name}\";",
        f"slicing_enabled = {'true' if form_data.get('slicing_enabled') == 'on' else 'false'};",
        f"bed_dimension = {form_data.get('bed_dimension', 200)};", f"num_pieces = {num_pieces};" ]

    temp_scad_filename = f"{uuid.uuid4()}.scad"
    temp_scad_filepath = os.path.join(session_dir, temp_scad_filename)
    scad_template_path = os.path.join(BASE_DIR, 'parametric_model.scad')
    
    with open(scad_template_path, 'r') as f: lines = f.readlines()
    start_marker, end_marker = "// --- User Configurable Parameters ---", "// --- End of Parameters ---"
    start_index, end_index = -1, -1
    for i, line in enumerate(lines):
        if start_marker in line: start_index = i
        if end_marker in line: end_index = i; break
    if start_index == -1 or end_index == -1: raise ValueError("Template file is missing parameter markers.")
    
    new_scad_content_lines = lines[:start_index + 1] + params + lines[end_index:]
    with open(temp_scad_filepath, 'w') as f: f.write("".join(new_scad_content_lines))
    
    output_name = f"{part_name.capitalize()}"
    output_name += f"_Part_{slice_index+1}" if form_data.get('slicing_enabled') == 'on' else ""
    output_name += ".stl"
    output_path = os.path.join(session_dir, output_name)
    
    try:
        command = ['openscad', '-o', output_path, temp_scad_filepath, '-D', f'$t={slice_index}']
        result = subprocess.run(command, check=True, timeout=90, capture_output=True, text=True)
        os.remove(temp_scad_filepath)
        return output_name
    except subprocess.CalledProcessError as e:
        print("\n--- OPENSCAD ERROR ---"); print(f"File Location: {temp_scad_filepath}")
        print("\n--- OpenSCAD Output (stderr): ---\n", e.stderr); print("------------------------\n")
        raise e

@app.route('/')
def index(): return render_template('index.html')

@app.route('/generate_parts', methods=['POST'])
def generate_parts():
    form_data = request.form
    session_id = str(uuid.uuid4())
    session_dir = os.path.join(GENERATED_FILES_DIR, session_id)
    os.makedirs(session_dir)
    try:
        main_part_name = form_data.get('part_to_render', 'left')
        generated_files = []
        
        if form_data.get('slicing_enabled') == 'on':
            bed_dim = float(form_data.get('bed_dimension', 200)) - 20
            part_length = float(form_data['window_height']) if main_part_name in ['left', 'right'] else float(form_data['window_width'])
            num_pieces = math.ceil(part_length / bed_dim) if bed_dim > 0 else 1
            for i in range(num_pieces):
                generated_files.append(render_openscad_part(form_data, main_part_name, session_dir, slice_index=i, num_pieces=num_pieces))
        else:
            generated_files.append(render_openscad_part(form_data, main_part_name, session_dir))

        if form_data.get('request_type') == 'preview':
            file_urls = [f'/temp/{session_id}/{f}' for f in generated_files]
            return jsonify({'files': file_urls})
        else: # 'download'
            zip_filename = 'window_vent_kit.zip'
            zip_path = os.path.join(GENERATED_FILES_DIR, zip_filename)
            with zipfile.ZipFile(zip_path, 'w') as zipf:
                for f in generated_files: zipf.write(os.path.join(session_dir, f), arcname=f)
            @after_this_request
            def cleanup(response):
                try: os.remove(zip_path); shutil.rmtree(session_dir)
                except Exception as e: print(f"Error during cleanup: {e}")
                return response
            return send_file(zip_path, as_attachment=True, download_name=zip_filename)
            
    except Exception as e:
        print(f"An error occurred. Debugging files may be available in: {session_dir}")
        return jsonify({"error": f"Failed during part generation: {e}"}), 500

@app.route('/temp/<session_id>/<filename>')
def serve_temp_file(session_id, filename): return send_from_directory(os.path.join(GENERATED_FILES_DIR, session_id), filename)

def find_free_port(start_port=5000):
    port = start_port
    while port < start_port + 100:
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s: s.bind(('127.0.0.1', port))
            return port
        except OSError: port += 1
    return None

if __name__ == '__main__':
    host = '0.0.0.0'
    port = find_free_port()
    if port is None: print("Could not find a free port.")
    else:
        print(f"SUCCESS! Server starting on http://localhost:{port}")
        waitress.serve(app, host=host, port=port)