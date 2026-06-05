#ifndef _UNPACK_AUTO_H_
#define _UNPACK_AUTO_H_

#define HEX2DEC(a) ( ((a) > 96) ? ((a) - 87) : ((a) - 48) )

#define DOORLAMP_ID                    100
#define TURNLEFTSIGNALLAMP_ID          101

int DoorLamp_Unpack(int sof, int input_id, int FD, int dlc, unsigned char* data, int* output);
int TurnLeftSignalLamp_Unpack(int sof, int input_id, int FD, int dlc, unsigned char* data, int* output);

#endif