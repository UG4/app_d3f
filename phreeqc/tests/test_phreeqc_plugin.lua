--------------------------------------------------------------------------------
--   Lua - Script to simply test basic functionality of the PhreeqC plugin.
--
--         This scripts requires the PhreeqC plugin (including a valid PhreeqC
--         library)!
--         The script is intended to be (+/-) minimal, but problem setup is
--         "d3f-like".
--
--   Begin: 11122015
--
--   For configuration and building the PhreeqC plugin see the corresponding
--   README file in plugin directory ($UG4_ROOT/plugins/PhreeqC).
--
--   Run this script, e.g.:
--
--   cd $UG4_ROOT/bin
--   ugshell -ex ../apps/d3f_app/phreeqc/test_phreeqc_plugin.lua -logtofile test.log
--
--------------------------------------------------------------------------------
PluginRequired("PhreeqC")
PluginRequired("Limex")
PluginRequired("d3f")

PrintBuildConfiguration()
ug_load_script("../d3f_util.lua") 


--------------------------------------------------------------------------------
-- Checking for parameters (begin)
--------------------------------------------------------------------------------
dim = util.GetParamNumber("-dim", 2, "Dimension of the problem", {1,2,3})
--if dim == 2 then
   --
--end

local ug4_root_dir = os.getenv("UG4_ROOT")

local phreeqc_db = ug4_root_dir.."/plugins/PhreeqC/externals/iphreeqc/database/phreeqc.dat"
print (phreeqc_db)

local phreeqc_in = ug4_root_dir.."/apps/d3f_pluplus_app/phreeqc/ex11_ug4"
print (phreeqc_in)


-- Problem parameters
problem = 
{ 
	-- Set in- and output files for PhreeqC (tables as in d3f scripts)
	phreeqc_reaction = 
	{
	      phreeqc_database    = phreeqc_db,
	      gnuplotfilebasename = "Example_11",
	      phreeqc_inputfile   = phreeqc_in,
	      no_of_cells = 40, -- should be: 40
	      phreeqc_outputfile  = "ex11.out",
	},

	transport = 
	{
	      -- Comma separated list (no spaces!) of all elements that have to be transported (solutes),
	      -- as specified in the SOLUTION block of the PhreeqC input file - this unfortunately adds a bit of redundancy:
	      -- phreeqc_pollutants = "Ca,Cl,Na,K,N(5),pH,pe,wm", - as specified in 'RNT/rnt/ex11/config/pollutant'
	      --phreeqc_pollutants = "Ca,Cl,Na,K,N(5)", -- restricted set since PhreeqC's ListComponents does not list pH, pe, wm ...
	      phreeqc_pollutants = "Ca,Cl,K,N,Na", -- restricted set since PhreeqC's ListComponents does not list pH, pe, wm ... Order as given by PhreeqC's 'ListComponents()'
	}
}

-- Initialize ug4 for the dimension and the algebra - necessary
InitUG(dim, AlgebraType("CPU", 1));

print("")

--print("--------------------------------------------------------------------------------")
--print("---   I. Proof of concept: Call some dummy functions of the plugin:          ---")
--print("--------------------------------------------------------------------------------")
--PhreeqCPluginSaysHello()
--PhreeqCPluginCrashes()
--PhreeqCPluginCrashesFatal()
--print("--------------------------------------------------------------------------------")
--print("")

--print("--------------------------------------------------------------------------------")
--print("---  II. Proof of concept: Call PhreeqC functionality via S1TPhreeqC methods:---")
--print("--------------------------------------------------------------------------------")
--local MyPhreeqC
--MyPhreeqC = S1TPhreeqC()
--MyPhreeqC:set_verbosity(3)
--exit()


--[[

print("--------------------------------------------------------------------------------")
print("--- III. Proof of concept: Solve a simple PhreeqC stand-alone example.       ---")
print("---      The problem is hardcoded in the plugin code, S1TPhreeqC method      ---")
print("---      'solve_example()':                                                  ---")
print("--------------------------------------------------------------------------------")
print("Create a S1TPhreeqC object ...")
local MyPhreeqC
MyPhreeqC = S1TPhreeqC()
print("")
print("... and set PhreeqC database:")
MyPhreeqC:set_phreeqc_database(problem.phreeqc_reaction.phreeqc_database)
print("")
print("Then call 'solve_example()'")
MyPhreeqC:solve_example() -- needs execution of set_phreeqc_database() earlier on!
print("--- Finished! ------------------------------------------------------------------")
print("")
--]]

print("--------------------------------------------------------------------------------")
print("---  IV. Proof of concept: Solve a simple PhreeqC stand-alone example.       ---")
print("---      Now the problem definition is read from PhreeqC input file:         ---")
print("--------------------------------------------------------------------------------")
local MyPhreeqC = UG4PhreeqC()
print("We now set PhreeqC database, input file and output file first:")
MyPhreeqC:set_phreeqc_database(problem.phreeqc_reaction.phreeqc_database)
MyPhreeqC:set_phreeqc_inputfile(problem.phreeqc_reaction.phreeqc_inputfile)
MyPhreeqC:set_phreeqc_outputfile(problem.phreeqc_reaction.phreeqc_outputfile)
print("")
--MyPhreeqC:init_phreeqc()
-- MyPhreeqC:call_phreeqc()
	
print("")
print("--------------------------------------------------------------------------------")
--print("If nothing is printed here as 'selected ouput' add a block 'SELECTED_OUTPUT' to the input file!") -- Adding such a block does not help!?
print("")
print("--- Finished! ------------------------------------------------------------------")
print("")

print("--------------------------------------------------------------------------------")
print("--- Test PhreeqC plugin - END!                                               ---")
print("--------------------------------------------------------------------------------")
