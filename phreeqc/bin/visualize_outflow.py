"""
Outflow Data Visualization Tool

This script reads PHREEQC outflow files and generates a PDF plot showing the 
concentration of chemical species over simulation steps.

Input File Format:
- Lines starting with '#' are ignored, except for the header specifying the format.
- Data columns are expected to be tab or space separated.
- The last column is assumed to be the 'step'.

Usage:
    python visualize_outflow.py <path_to_out_file>

Example:
    python visualize_outflow.py ug4-phreeqc_..._st0120.out
"""
import matplotlib.pyplot as plt
import pandas as pd
import numpy as np
import os
import sys

def plot_outflow_data(file_path):
    """
    Parses the outflow data file and saves a concentration vs step plot as a PDF.

    Args:
        file_path (str): Path to the .out file containing the chemical data.
        
    Returns:
        None: Saves a PDF file in the same directory as the input file.
    """
    data = []
    species_names = []
    
    # Read file and filter out comments starting with '#'
    try:
        with open(file_path, 'r') as f:
            for line in f:
                line = line.strip()
                if not line:
                    continue
                
                if line.startswith('#'):
                    # Extract species names from the header line.
                    # We look for the line that lists the column names (e.g., # Ca Cl K...)
                    # We skip the meta-info lines like 'Outflow values', 'Content of cell', and 'Format:'
                    if not any(keyword in line for keyword in ['Outflow', 'Content', 'Format:']):
                        # Remove the '#' and split the line into components
                        parts = line.lstrip('#').split()
                        if parts:
                            species_names = [p.strip() for p in parts]
                    continue
                
                # Parse data rows
                try:
                    row = [float(val) for val in line.split()]
                    data.append(row)
                except ValueError:
                    # Skip lines that cannot be converted to float
                    continue
                    
    except FileNotFoundError:
        print(f"Error: File {file_path} not found.")
        return
    except Exception as e:
        print(f"An error occurred: {e}")
        return

    if not data:
        print("No data found in the file.")
        return

    # --- Dynamic Header Handling ---
    # If header parsing failed, create generic names
    if not species_names or len(species_names) != len(data[0]):
        num_cols = len(data[0])
        species_names = [f"Species_{i}" for i in range(num_cols - 1)] + ['step']
        if not species_names:
            print("Warning: Could not parse species names from header. Using generic labels.")

    # Convert to DataFrame
    df = pd.DataFrame(data, columns=species_names)
    
    # Ensure the x-axis is the last column ('step')
    x_col = species_names[-1]
    x = df[x_col]
    
    plt.figure(figsize=(12, 7))
    
    # Plot all columns except the last one (step)
    plot_species = species_names[:-1]
    for s in plot_species:
        plt.plot(x, df[s], label=s)

    plt.title(f"Outflow Concentration over Step\n{os.path.basename(file_path)}")
    plt.xlabel(x_col)
    plt.ylabel("Concentration")
    # plt.yscale('log') # Log scale for wide range of concentrations
    plt.grid(True, which="both", ls="-", alpha=0.5)
    plt.legend()
    
    # Save as PDF
    output_filename = os.path.splitext(file_path)[0] + ".pdf"
    plt.savefig(output_filename)
    plt.close() 
    print(f"Plot successfully saved to: {output_filename}")

if __name__ == "__main__":
    if len(sys.argv) > 1:
        file_path = sys.argv[1]
        plot_outflow_data(file_path)
    else:
        print("Usage: python visualize_outflow.py <path_to_out_file>")
        print("Example: python visualize_outflow.py ug4-phreeqc_..._st0120.out")