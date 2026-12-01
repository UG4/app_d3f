# PhreeqC's "Example 11" 

describes the advective transport of some "`infilling"' or "`flushing solution"'
flowing through a column that contains an "`initial solution"' and a cation
exchanger. Simulated is the chemical composition of the "`outflowing solution",
or the "`effluent"'.

A detailed description can be found at
http://wwwbrr.cr.usgs.gov/projects/GWC_coupled/phreeqc/html/final-80.html

## Config
* Initial solution: sodium-potassium-nitrate solution (i.e. Na - K - N(5)) in
  equilibrium with the cation exchanger
* Flushing solution: calcium chloride (Ca - Cl)
  ==> components are Ca, Cl, Na, K, N(5), plus components for pH, pe and mw
  value
  ==> 8 components.
* Exchangers and all other PhreeqC reactants are handled by PhreeqC plugin
  via IPhreeqC's "dump string mechanism".
  I.e. the current state of a PhreeqC cell is saved in RAW format in a dump
  string from which the state can be reestablished after the next time step
  and before reactions are computed. After that the new state of the cell is
  dumped (stored) again in its dump string.
  
* The column consists of 40 cells, each 0.002 m long. 
* Flow is simulated by shifting "content" of a cell to the next cell in 720 s
  ==> velocity = 0.002 m / 720 s =  2.77778e-06 m/s

Results (as described in the example):
* Chloride is a conservative solute and arrives in the effluent at about one
  pore volume.
* The sodium initially present in the column exchanges with the incoming
  calcium and is eluted as long as the exchanger contains sodium. The midpoint
  of the breakthrough curve for sodium occurs at about 1.5 pore volumes.
* Because potassium exchanges more strongly than sodium (larger log K in the
  exchange reaction), potassium is released after sodium.
* Finally, when all of the potassium has been released, the concentration of
  calcium increases to a steady-state value equal to the concentration in the
  infilling solution.

Input file for ug4 / ug4-s1t:

ug4_phreeqc.lua
