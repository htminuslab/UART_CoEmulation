//-------------------------------------------------------------------------------------------------
// Modelsim_FLI_UART
//
// Connect 8bits I/O port to PC UART function calls
//
// https://github.com/htminuslab            
//  
//-------------------------------------------------------------------------------------------------
// Version   Author          Date          Changes
// 0.1       Hans Tiggeler   28 Sep 2025 
//-------------------------------------------------------------------------------------------------
#include "uart2par_fli.h"

int debug=0;

static void rxuart_proc(void *param);  
static void txuart_proc(void *param); 


//-------------------------------------------------------------------------------------------------
// Release Malloc'd memory and comport
//-------------------------------------------------------------------------------------------------
void call_cleanup(void * param)
{
	inst_rec * ip = (inst_rec *)param;			
	mti_PrintMessage("Cleaning up.....\n");
	close_comport(ip->datacomport);	
	mti_Free(ip);
}

//-------------------------------------------------------------------------------------------------
// User issues a restart, reset the design
//-------------------------------------------------------------------------------------------------
void call_restart(void * param)
{
	mti_PrintMessage("Toggle RESET pin on prototype board.....\n");
	call_cleanup(param);
}

//-------------------------------------------------------------------------------------------------
// Read VHDL Generic
//-------------------------------------------------------------------------------------------------
void read_generics(mtiInterfaceListT *generics, int *datacom)//, int *cmdcom)
{
    mtiInterfaceListT *glp;
    
    for (glp = generics; glp != NULL; glp = glp->nxt) {
        if (strcmp(glp->name, "datacom") == 0) {
            *datacom = glp->u.generic_value;
        }
    }
}

void drive_lv_uint(mtiSignalIdT bus, mtiDriverIdT * drivers, uint8_t newval, mtiDelayT delay)
{
	char 	* sigval;
	mtiInt32T arraylen;
	
	arraylen=mti_TickLength(mti_GetSignalType(bus));
	sigval = (char *)mti_GetArraySignalValue(bus, 0);
	
	if (arraylen>8) {
		mti_PrintFormatted("*** ERROR: Vector length %d > 8bits\n",arraylen);
		mti_FatalError(); 											// Do not continue
	} else {
		for (int i=arraylen-1;i>=0;i--) { 
			sigval[i]= (newval&1) ? STD_LOGIC_1 : STD_LOGIC_0;
		 	mti_ScheduleDriver(drivers[i], (long)sigval[i], delay, MTI_INERTIAL );
			newval>>=1;
		}
	}	
}

void cif_init(mtiRegionIdT region, char *param, mtiInterfaceListT *generics, mtiInterfaceListT *ports)
{
    inst_rec     *ip;												// Declare ports			
    mtiProcessIdT proc1,proc2;//,proc3;	   							// current process id
	mtiDriverIdT driver_dbuso;
	
	int dcom=0;	
	char datacomport[64]="\\\\.\\COM0";								// TX/RX Keys/CT
	
	mti_PrintMessage("Starting UART2PAR FLI");	
	mti_GetProductVersion();										// Used for Debugger

    ip = (inst_rec *)mti_Malloc(sizeof(inst_rec));	   				// allocate memory for ports
	
    ip->clk    = mti_FindPort(ports, "clk");
    ip->resetn = mti_FindPort(ports, "resetn");
    ip->rd     = mti_FindPort(ports, "rd");
	ip->wr     = mti_FindPort(ports, "wr");
	ip->dbusi  = mti_FindPort(ports, "dbusi");
	
	ip->dbuso 	 = mti_FindPort(ports, "dbuso");	
	driver_dbuso = mti_CreateDriver(ip->dbuso);						
	ip->dbuso_elems = mti_GetDriverSubelements(driver_dbuso, 0);	
	
	ip->rdrf   = mti_CreateDriver(mti_FindPort(ports, "rdrf"));		// Add driver    	  	
                
    proc1 = mti_CreateProcess("rxuart_proc", rxuart_proc, ip);
    mti_Sensitize(proc1, ip->clk, MTI_EVENT);	 					// Add sensitivity signals
    mti_Sensitize(proc1, ip->resetn, MTI_EVENT);
	mti_SetDriverOwner(driver_dbuso,proc1);
	mti_SetDriverOwner(ip->rdrf,proc1);

    proc2 = mti_CreateProcess("txuart_proc", txuart_proc, ip);
    mti_Sensitize(proc2, ip->wr, MTI_EVENT);	 					// Add sensitivity signals
		
	read_generics(generics,&dcom);//,&ccom);							// Read the 2 comports from generics
	sprintf(datacomport,"\\\\.\\COM%d",dcom);

	//---------------------------------------------------------------------------------------------
	// Open Data Comport 
	//---------------------------------------------------------------------------------------------
	if ((ip->datacomport=open_comport(datacomport, BAUDRATE, 0))==INVALID_HANDLE_VALUE) {
      	mti_PrintFormatted("\nFailed to open comport %s\n",datacomport);
      	mti_FatalError(); 
	}
	flushcom(ip->datacomport);

	mti_AddQuitCB(call_cleanup,ip);
	mti_AddRestartCB(call_restart,ip);
	
	mti_PrintFormatted("%s opened at %d N,8,1,0\n",datacomport,BAUDRATE);
	
}

static void rxuart_proc(void *param)								// Receive from PC, transmit to DUT					
{
	inst_rec * ip = (inst_rec *)param;
	static int nb=0;												// Number of received bytes
	static int bufptr=0;											// Buffer pointer
	static unsigned char buf[RXBUFFER];

	enum rxstates_enum {wait4com,wrdata,wait4rd,waitrd0};
	static enum rxstates_enum rxstate=wait4com;

	if (mti_GetSignalValue(ip->resetn)==STD_LOGIC_0) { 				// Async Reset active low
		mti_ScheduleDriver(ip->rdrf, STD_LOGIC_0, 0, MTI_INERTIAL);	// 
	} else {
		if (mti_GetSignalValue(ip->clk)==STD_LOGIC_1) {				// Rising Edge
		
			switch(rxstate) {										// Receive from PC, shift out to DUT								
				case wait4com:	
					if ((nb=poll_comport(ip->datacomport,buf, RXBUFFER))) {// Any characters pending from "real" UART? 	
						if (debug) mti_PrintFormatted("Received %d character(s)\n",nb);
						bufptr=0;					
						rxstate=wrdata;						
					}
					break;
					
				case wrdata: 										// Write data						
					drive_lv_uint(ip->dbuso, ip->dbuso_elems, (uint8_t) buf[bufptr], 0);
					mti_ScheduleDriver(ip->rdrf, STD_LOGIC_1, 0, MTI_INERTIAL); 
					if (debug) mti_PrintFormatted("PC2DUT:0x%02x\n",(unsigned char)buf[bufptr]);
					rxstate=wait4rd;
					break;
					
				case wait4rd:
					if (mti_GetSignalValue(ip->rd)==STD_LOGIC_1) {	
						if (nb==bufptr) {
							rxstate=wait4com;						// Next buffer
						} else {														
							rxstate=waitrd0;						// wait RD to go low
						}
						mti_ScheduleDriver(ip->rdrf, STD_LOGIC_0, 0, MTI_INERTIAL); // Clear RDRF
					}
					break;
				case waitrd0:
					if (mti_GetSignalValue(ip->rd)==STD_LOGIC_0) {	
						bufptr++;
						rxstate=wrdata;								// Next char
					}
					break;
			}
		}
	}
}

static void txuart_proc(void *param)								// Receive from DUT, transmit to PC									
{
	inst_rec * ip = (inst_rec *)param;
	unsigned char txchar;
	
	if (mti_GetSignalValue(ip->wr)==STD_LOGIC_1) {					// Rising Edge

		char *byte = (char *)mti_GetArraySignalValue(ip->dbusi, NULL);

		for (int i=0; i<8;i++) {
			if (byte[i]==STD_LOGIC_1) txchar |= (1 << (7 - i));  	// Set bit (7-i)
		}

		if (debug) mti_PrintFormatted("DUT2PC:0x%x\n",txchar);
		write_comport(ip->datacomport,txchar);
		mti_VsimFree(byte);				
	}
}
