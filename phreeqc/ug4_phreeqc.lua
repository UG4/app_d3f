--------------------------------------------------------------------------------
--   Lua - Script to solve transport problems with (geochemical) reactions where
--         ug4 does the transport and PhreeqC computes reactions, like "Example 11"
--         from the PhreeqC example suite.
--
--         This scripts requires the PhreeqC plugin (including a valid PhreeqC
--         library)!
--         The script is intended to be (+/-) minimal, but problem setup is
--         "d3f-like".
--
--   Begin: 26112015ih (as a copy of thorium_chain_const_flow.lua)
--
--------------------------------------------------------------------------------
--   Definition of the PhreeqC problem to be solved per vertex:
--   1. Set the following LUA variables accordingly (see below):
--
--        problem.phreeqc_reaction.phreeqc_database
--        problem.phreeqc_reaction.phreeqc_inputfile
--        problem.phreeqc_reaction.phreeqc_outputfile
--
--   (The latter appears to be not used currently.)
--
--   2. In table 'problem.transport' edit the list of all elements that have to
--   be transported (solutes) by ug4 accordingly, given by the LUA variable:
--
--        problem.transport.phreeqc_pollutants
--
--   3. For every component in this list create/edit a block
--
--		{ 	cmp = "<Name>", 
--			...
--			initial = <initial value>,
--			boundary =
--			{
--				{ type = "level", bnd = "Inflow", value = <inflow value>  },
--				{ type = "out",   bnd = "Outflow"                         },
--			},
--		},
--
--   to specify proper initial values and boundary conditions (like in every d3f
--   script; if no condition is specified for a subset describing a domain
--   boundary automatically a Neumann 0 boundary condition is set for this subset).
--
--   4. Mofify names of output files to your needs.
--
--------------------------------------------------------------------------------
--   Note:
--   The concept of the ug4-PhreeqC coupling is intended to solve (in principle)
--   every kind of problem on a domain where reactions are computed by PhreeqC -
--   while this script is restricted to problems defined on a 1-D column of
--   cells - by simply specifying another PhreeqC input file (cf. LUA variable
--   'problem.phreeqc_reaction.phreeqc_inputfile' below), but currently only the
--   simulation of PhreeqC's "Example 11" problem has been proofed to be solvable
--   this way.

--   For some details about the coupling see the readme file of the PhreeqC
--   plugin.
--   For some details about PhreeqC's "Example 11" see the corresponding readme
--   file.
--
--------------------------------------------------------------------------------
--   Configuration of ug4 to activate the PhreeqC plugin:
--   cmake <other cmake parameters> -DPhreeqC=ON ..
--
--------------------------------------------------------------------------------
--   Complete current configuration:
--   cmake -DDIM="2" -DDEBUG=ON -DDEBUG_LOGS=ON -DCPU=1 -DSTATIC_BUILD=ON \
--         -DConvectionDiffusion=ON -Dd3f=ON -DSuperLU=ON -DPhreeqC=ON ..
--
--   For more details about building the PhreeqC plugin see the corresponding
--   README file in plugin directory ($UG4_ROOT/plugins/PhreeqC).
--
--------------------------------------------------------------------------------
--   Run this script, e.g.:
--
--   cd $UG4_ROOT/bin
--   ugshell -ex ../apps/d3f_app/phreeqc/ug4_phreeqc.lua -logtofile ug4_phreeqc_ex11.log
--
--------------------------------------------------------------------------------
--   Results:
--   * Molalities of transported components in the last cell for each time step
--     are written in "Gnuplot friendly" format to an output file in the
--     $UG4_ROOT/bin/ directory.
--     In addition similar files are written for each vertex and for each time step.
--   * The base name of these files is defined by LUA variable
-- 
--        problem.phreeqc_reaction.gnuplotfilebasename
-- 
--     (see below).
--   * In addition, if VTK output is activated in this script, results are also
--     written in VTK format
--   * The base name of these files is defined by LUA variable
-- 
--        problem.output.vtkname
-- 
--     (see also below).
--
--------------------------------------------------------------------------------
--   Graphical display of results by Gnuplot:
--   * A Gnuplot control file is provided together with this LUA script, intended
--     to plot results for PhreeqC's "Example 11" problem: ug4_phreeqc_ex11.gnu
--   * Copy it to your $UG4_ROOT/bin directory (or create a symlink).
--   * To display results graphically just execute Gnuplot with that control file
--     in a unix shell:
--
--     gnuplot ug4_phreeqc_ex11.gnu
--
--     See the "Usage" section at the beginning of the Gnuplot control file for details.

--
--   Graphical display of results:
--   Display of results by Gnuplot:
--   See "Usage" in the corresponding Gnuplot control file, 'ug4_phreeqc_ex11.gnu'.
--   Essentially: Just execute Gnuplot with that control file in a unix shell e.g.:
--
--   gnuplot ug4_phreeqc_ex11.gnu
--
--------------------------------------------------------------------------------
--   Graphical display of results by ParaView:
--   * To render the data of a time series generated by a simulation run of this
--     LUA script execute in a unix shell:
--
--     paraview --data=ug4_phreeqc_ex11.pvd
--
--     This starts ParaView and loads the time series data files described by the
--     pvd "container" file (assuming that 'paraview' points somehow to the
--     ParaView executable; for the Bash shell and ParaView on Mac OS X this can
--     be accomplished e.g. by defining an alias to the ParaView executable:
--     alias paraview='/Applications/paraview.app/Contents/MacOS/paraview').
--
--   * Further options in ParaView:
--     After loading the data for a 3-D representation of a 2-D problem add e.g.
--     the filter "Warp By Scalar" (menu "Filters > Search...", search for "Warp";
--     then adapt scaling factor if necessary).
--
--------------------------------------------------------------------------------
--[[
Unclear:
* How to specify temperature? Example 11: 25 °C for flushing and initial solution - see PhreeqC input.
  I assume that the temperature is considered fixed.
* Unit of concentration: Concentrations have to be given in mol/kgw instead of
  mmol/kgw:
http://books.genems.com/journals/cse/4-2/scripting%20languages/1-s2.0-S0098300411000653-main.pdf,
  p. 1659ff (similar in ftp://brrftp.cr.usgs.gov/pub/charlton/iphreeqc/IPhreeqc.pdf,
  sect. 3.3):
  "Some care is needed with the units of solutions and reactants when using
  IPhreeqc for reactive-transport simulations. ...

  "For reactive-transport calculations, it may be necessary to convert the
  solution compositions to concentration units (mol/L, ppm, or mass fraction,
  for example) for the transport calculation and then back to moles for the
  IPhreeqc calculations.

--]]
--------------------------------------------------------------------------------

PluginRequired("PhreeqC")

PrintBuildConfiguration()
ug_load_script("../d3f_util.lua") 



ARGS = {
    iVerb    = util.GetParamNumber("--verb", 3, "verbosity"),
    nTShifts   = util.GetParamNumber("--nTShifts", 120, "number of time shifts"),
    dim        = util.GetParamNumber("--dim", 2, "Dimension of the problem", {2,3}),
	diffusion   = util.GetParamNumber("--diffusion", 1e-16, "diffusion coefficient"),
	vtkFreq = util.GetParamNumber("--vtk-freq", 1, "output freqency for vtk")
}
--------------------------------------------------------------------------------
--Some global variables
--------------------------------------------------------------------------------
domain_length       = 0.08  -- [m] - for grids/channel_0.08x0.02_20-quads.ugx - is there a way to compute this from given grid?

-- Advective timestep 'Delta_t_A': 720 s, cell length 0.002 m
-- ==> pore velocity = 0.002 m / 720 s = 2.77778e-06 m/s
Delta_T             = 720 --720 -- [s]; original value for ex11: 720 s
Delta_x_Cell        = domain_length/40.0 -- [m] - with grids/channel_0.08x0.02_20-quads.ugx achieved by 2x refinement

-- Desired Darcy velocity = pore velocity = 0.002 m / 720 s = 2.77778e-06 m/s - pressure drop over the domain is calculated to match this velocity
v_D_Ex11 = Delta_x_Cell/Delta_T

global_porosity     = 0.25 -- arbitrary
global_diffusion    = ARGS.diffusion 

global_permeability = 1e-6 -- arbitrary
global_viscosity    = 1e-9 -- arbitrary

-- Assumption: The above velocity is the pore velocity v_p, but we define the filter velocity v_f = v_p * porosity
-- (Der Stroemungsteil berechnet die Filtrationsgeschwindigkeit v, Schadstoffe werden aber mit der Porengeschwindigkeit v/Porositaet transportiert.)
v_D_Ex11 = v_D_Ex11 * global_porosity --global_porosity

-- Set pressure at outflow and inflow boundary
-- Compute pressure difference that should achieve this velocity
-- v = -k/mu (grad p), grad p = (p1-p0)/L
Delta_p = -1.0 * global_viscosity/global_permeability * domain_length * v_D_Ex11
p_out = 0.0
p_in = p_out - Delta_p

--------------------------------------------------------------------------------
-- Checking for parameters (begin)
--------------------------------------------------------------------------------
--! spacial dimension - currently only dim = 2 valid
dim = 2 --util.GetParamNumber("-dim", 2, "Dimension of the problem", {2,3})

--! amount of output
--! set to 0 i.e. for time measurements,
--! >= 1 for writing matrix files etc.


--! Problem parameters, modifiable by command line parameters

--! number of time shifts
local nTShifts = ARGS.nTShifts

--[[
---- This is the problem setting. It contains all relevant informations on the
---- problem that is to be solved. 
----
---- Using the {}-brackets subsections for problem parameters are grouped.
--]]

function PressureGradient(x,y,t) return (p_out - p_in) * (x/domain_length) end

problem = 
{ 
      -- The domain specific setup
	domain = 
	{
		dim = 2,
		grid = "grids/channel_0.08x0.02_20-quads.ugx",
		subsetlist = "Medium, Inflow, Outflow, Top, Bottom",
		numRefs = 2,
		numPreRefs = 0,
	},

	-- Set in- and output files for PhreeqC (tables as in d3f scripts)
	-- This subsection, if existing, sets the pre and postprocess function
	-- for PhreeqC in d3f_util.lua so that these methods are defined and
	-- can be called by 'util.SolveNonlinearTimeProblem()' (defined in
	-- ~/ug4/ugcore/scripts/util/time_step_util.lua) after each time step (26112015ih)
	phreeqc_reaction = 
	{
	      phreeqc_database    = "../plugins/PhreeqC/externals/iphreeqc/database/phreeqc.dat",
	      phreeqc_inputfile   = "../apps/d3f_plusplus_app/phreeqc/phr/ex11_ug4_with_block_selected_output.phr",
	      phreeqc_print2outputfile = true, -- {true, false};
	      phreeqc_outputfile  = "ex11_ug4.out", -- overwrites default 'phreeqc.id.out' (id = 0 with only one instance of IPhreeqC) if set via m_IPHreeqc.SetOutputFileName()
	      phreeqc_keywords    = "solution,exchange", -- PhreeqC keywords to handle (used in construction of DUMP string)
	      gnuplotfilebasename = "ug4-phreeqc_exp11", --"Example_11", with reactions
	      verbosity           = ARGS.iVerb,
	      evalpoint           = {40*0.002, 0.01}, -- evaluation point for "breakthrough curve" (normally at outflow boundary)
	      doAdvectionShift    = false, -- normally false; set to true to  replace d3f transport by a simple advection shift
	      doReactions         = true, -- normally true;  set to false to omit reaction step (define closure() so that call_print() is called instead of call_phreeqc())
	},

	-- The density-driven flow setup
	-- Test: Set parameters of dd flow so that a prescribed velocity of 2.77778e-6 m/s results.
	-- Darcity velocity v_D = -K/µ * grad p  = -K/µ * delta p / l, where K = permeability, µ = viscosity,
	-- grad p = pressure gradient, here: grad p = delta p / l,  l = length of domain in x (flow) direction.
	-- 
	-- ==> delta p = -µ/K * l * v_D;
	--
	-- with K = 1e-9 m^2, µ = 1e-3 Pa s,  l = 0.08 m
	-- ==> delta p = - 1e-3 Pa s / 1e-9 m^2 * 0.08 m * 2.77778e-6 m/s = 0.08 * 2.77778 Pa = -0.2222224 Pa (for computation via Spotlight: 0,08 * 2,77778 = 0,2222224)
	-- with K = 1e-12: delta p = -0.2222224 Pa * 1e-9 / 1e-12 = -222.2224 Pa
	flow = 
	{
		-- haline not required...
		type = "haline",
		cmp = {"c", "p"},

		gravity = "no",   -- [ m s^{-2}] ("standard", "no" or numeric value)
		density = 					
		{	"const", 				-- density function ["const", "linear", "ideal"]
			min = 1000,				-- [ kg m^{-3} ] 
			max = 1000 				-- [ kg m^{-3} ]
		},	
		
		viscosity = 
		{	
			"const",				-- viscosity function ["const", "linear", "real"] 
			min = global_viscosity, --1e-3				-- [ kg m^{-3} ] 
			max = global_viscosity, --1e-3				-- [ kg m^{-3} ]
			brine_max = 0		
		},
		
		porosity 	= global_porosity, 
		diffusion	= global_diffusion, 
		permeability = global_permeability, 
		alphaL		= 0.0,
		alphaT		= 0.0,

		upwind 		= "partial",			-- no, partial, full 
		boussinesq	= true,				-- true, false
		
		initial = 
		{
			{ cmp = "c", value = 0.0 },		
			{ cmp = "p", value = "PressureGradient" }

		},
		
		boundary = 
		{
			{ type = "level", bnd = "Inflow",  cmp = "c", value = 0.0   },
			{ type = "level", bnd = "Outflow", cmp = "c", value = 0.0   }, 
			
			-- pressure gradient
			{ type = "level", bnd = "Inflow",  cmp = "p", value = p_in  },
			{ type = "level", bnd = "Outflow", cmp = "p", value = p_out },
		},
	},

	-- The transport setup
	transport = 
	{
	      numTimeShifts       = nTShifts,

	      rockdensity = 2500,  -- [ kg / m^3 ]

	      -- Comma separated list (no spaces!) of all elements that have to be transported (solutes),
	      -- as specified in the SOLUTION block of the PhreeqC input file - this unfortunately adds a bit of redundancy:
	      phreeqc_pollutants  = "Ca,Cl,K,N,Na", -- restricted set since PhreeqC's ListComponents does not list pH, pe, wm ... Order as given by PhreeqC's 'ListComponents()'
	      phreeqc_unit       = "mmol/kgw", -- as defined in PhreeqC input file - currently not used in code

	      -- Flushing solution: Ca and Cl:
	      { 	
			cmp = "Ca", 
			diffusion = global_diffusion, 		-- [ m^2 / s ]
			Kd = 0.0, 			-- [ m^3 / kg ]
			initial = 0.0,
			boundary =
			   {
			      { type = "level", bnd = "Inflow", value = 0.6e-3  }, --mmol/kgw
			      { type = "out",   bnd = "Outflow"              },
			   },
	      },

	      { 	
			cmp = "Cl", 
			diffusion = global_diffusion, 		-- [ m^2 / s ]
			Kd = 0.0, 			-- [ m^3 / kg ]
			initial = 0.0,
			boundary =
			   {
			      { type = "level", bnd = "Inflow", value = 1.2e-3  },  --mmol/kgw
			      { type = "out",   bnd = "Outflow"              },
			   },
	      },

	      -- Initial solution: Na, K and N(5):
	      { 	
			cmp = "K", 
			diffusion = global_diffusion, 		-- [ m^2 / s ]
			Kd = 0.0, 			-- [ m^3 / kg ]
			initial = 0.2e-3, --mmol/kgw
			boundary =
			   {
			      { type = "level", bnd = "Inflow", value = 0.0  },
			      { type = "out",   bnd = "Outflow"              },
			   },
	      },

	      { 	
			cmp = "N",                      -- actually 'N(5)'
			diffusion = global_diffusion, 		-- [ m^2 / s ]
			Kd = 0.0, 			-- [ m^3 / kg ]
			initial = 1.2e-3, --mmol/kgw
			boundary =
			   {
			      { type = "level", bnd = "Inflow", value = 0.0  },
			      { type = "out",   bnd = "Outflow"              },
			   },
	      },

	      { 	
			cmp = "Na", 
			diffusion = global_diffusion, 		-- [ m^2 / s ]
			Kd = 0.0, 			-- [ m^3 / kg ]
			initial = 1.0e-3, --mmol/kgw
			boundary =
			   {
			      { type = "level", bnd = "Inflow", value = 0.0  },
			      { type = "out",   bnd = "Outflow"              },
			   },
	      },

	      -- cb, H, O - inflow and initial values from PhreeqC's selected output for PhreeqC cell 0 and 1 (ch, H, O instead of former pH value, pe value and wm (water mass iirc)): 
	      { 
			-- Purpose of section needs to be clarified.	
			cmp = "cb", -- "pH", -- Could be charge balance.
			diffusion = global_diffusion, 		-- [ m^2 / s ]
			Kd = 0.0, 			-- [ m^3 / kg ]
			initial = -3.433287e-16,
			boundary =
			   {
			      { type = "level", bnd = "Inflow", value = 4.965283e-16  },
			      { type = "out",   bnd = "Outflow"              },
			   },
	      },

	      { 	cmp = "H", -- "pe", 
			diffusion = global_diffusion, 		-- [ m^2 / s ]
			Kd = 0.0, 			-- [ m^3 / kg ]
			initial = 1.110124e+02, -- 2*molarity of water in mol/L
			boundary =
			   {
			      { type = "level", bnd = "Inflow", value = 1.110124e+02 },
			      { type = "out",   bnd = "Outflow"              },
			   },
	      },

	      { 	cmp = "O", -- "wm", 
			diffusion = global_diffusion, 		-- [ m^2 / s ]
			Kd = 0.0, 			-- [ m^3 / kg ]
			initial = 5.551035e+01, -- molarity of water in mol/L
			boundary =
			   {
			      { type = "level", bnd = "Inflow", value = 5.550675e+01  },
			      { type = "out",   bnd = "Outflow"              },
			   },
	      },
	},

	-- Solver and time step config.	
	solver =
	{
	    type = "newton",
	    lineSearch = "none",   		-- ["standard", "none"]
	    convCheck = {
		 	type		= "standard",
		 	iterations	= 10,		-- maximum number of iterations
		 	absolute	= 1e-12,		-- absolut value of defect to be reached; usually 1e-7 - 1e-9
		 	reduction	= 1e-10,		-- reduction factor of defect to be reached; usually 1e-6 - 1e-8
		 	verbose		= true		-- print convergence rates if true
	    },
	      
	    linSolver = "superlu",
	},

	time = 
	{
	    control	= "limex",
	    start 	= 0.0      * Delta_T, -- [s]  start time point
	    stop	= nTShifts * Delta_T, -- [s]  end time point
	    dt	= 1.0      * Delta_T, -- [s]  initial time step
	    dtmin	= 1e-5     * Delta_T, -- [s]  minimal time step
	    dtmax	= 1.0      * Delta_T, -- [s]  maximal time step
	    dtred	= 1e-1,		      -- [1]  reduction factor for time step
	    tol 	= 1e-2,		      --
	      
		
 		limexDesc = {
     		nstages = 2,  -- use 2 stages
     		steps = {1,2,3,4},
		
     		tol   = 1e-3, -- 1% error tolerance
			strictNorm = 1,				-- relative error norm for every component 

			dampScheideggerOPT = 0,  	-- reduced Jacobian
			partialVeloMaskOPT = 1,		-- reduced Jacobian
			
			conservative = true 		-- disable extrapolation (to avoid negative concentrations)

    	}, 

		--startstep = {dt = 0.001*Delta_T} -- comment 'startstep' out to avoid execution of "adjustment mini-time step" in d3f_util.lua
	},
	
	output = 
	{
	}
}

if (ARGS.vtkFreq > 0) then
	problem.output =
	{
	    freq	= 1, 	-- prints every x timesteps
		binary 	= true,	-- format for vtk file	
		{ file = "vtk/phreeqc_exp11", type = "vtk", data = {"p", "q", "Ca", "Cl", "K", "N", "Na"} }
	}
end





-- Display parameters (or defaults):
print(" General parameters chosen:")
if problem.phreeqc_reaction then
   print("    verbosity     = " .. problem.phreeqc_reaction.verbosity .. " (verbosity level of PhreeqC plugin)")
end
print("    dim           = " .. problem.domain.dim                 .. " (spatial dimension)")
print("    grid          = " .. problem.domain.grid                .. " (grid file)")
print("    numRefs       = " .. problem.domain.numRefs             .. " (number of refinements)")
print("    numPreRefs    = " .. problem.domain.numPreRefs          .. " (number of pre refinements)")
print("    numTimeShifts = " .. problem.transport.numTimeShifts    .. " (number of time shifts)")
print("    Delta t       = " .. problem.time.dt                    .. " (initial time step)")
print("    t stop        = " .. problem.time.stop                  .. " (end time point)")

print(" Flow parameters chosen:")
print("    Permeability  = " .. problem.flow.permeability .. " m^2")
print("    Viscosity     = " .. problem.flow.viscosity.max .. " Pa s")
-- Apparently the following loop extracts the first row with bnd = "Inflow" and cmp = 'p':
for k, b in pairs(problem.flow.boundary) do
   if string.match(b.bnd, "^Inflow") and b.cmp == "p" then
      p_in = b.value
   end
end
print("    p_in          = " .. p_in .. " Pa (read from LUA table)")
print("    p_out         = " .. p_out .. " Pa (Note: This is the initially assigned value (cf. above) TODO: Read it too from LUA table!)")
print("    Delta p       = " .. Delta_p .. " Pa")
Delta_x = domain_length
print("    Delta x       = " .. Delta_x .. " m")
print(" Desired Darcy velocity v_D:")
print("    v_D           = " .. v_D_Ex11 .. " m/s")
print(" Computed Darcy velocity v_D = -K/µ * grad p  = -K/µ * delta p / delta x:")
v_D = - problem.flow.permeability / problem.flow.viscosity.max * Delta_p / Delta_x
print("    v_D           = " .. v_D .. " m/s")
if problem.phreeqc_reaction then
   print("    doReactions      = " .. tostring(problem.phreeqc_reaction.doReactions) .. " (boolean)")
   print("    doAdvectionShift = " .. tostring(problem.phreeqc_reaction.doAdvectionShift) .. " (boolean)")
end

--exit() -- TMP

if problem.phreeqc_reaction then
   print("--------------------------------------------------------------------------------")
   print("--- PhreeqC plugin: ug4 - PhreeqC  - Begin                                   ---")
   print("--------------------------------------------------------------------------------")
else
   print("--- PhreeqC plugin is NOT called                                             ---")
end

-- invoke the solution process
util.d3f.solve(problem);

print("Results:")
if problem.phreeqc_reaction then
   print("1. Breakthrough curve")
   MyPhreeqC:print_outflow(problem.transport.numTimeShifts)
   print("Use e.g. python tool to plot the content of the outputfile, e.g. by executing")
   print("   python3.12 d3f_plusplus_app/phreeqc/bin/visualize_outflow.py ug4-phreeqc_exp11_bt_ss0.08_st0120.out")
 end
("--------------------------------------------------------------------------------")
print("")

if problem.phreeqc_reaction then
   print("--------------------------------------------------------------------------------")
   print("--- PhreeqC plugin - END!                                                    ---")
   print("--------------------------------------------------------------------------------")
end
