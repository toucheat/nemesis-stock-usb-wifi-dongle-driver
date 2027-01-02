// SPDX-License-Identifier: GPL-2.0-only
// USB Wi-Fi Dongle Driver 1.1.2, toucheat. Build with Zig 0.13.0.
// zig cc -target arm-linux-musleabi -mcpu=baseline -Os -static -s watch.c -o package/bin/usb-events
#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/netlink.h>
#include <linux/rtnetlink.h>
#include <net/if.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/prctl.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#ifndef SHELL
#define SHELL "/system/bin/sh"
#endif
#define DEV "wlan0"
enum {TIME=0, USB=10, LINK=11, RESCAN=12, FAILED=13};
static int subscribe(int proto,unsigned groups){
 int fd=socket(AF_NETLINK,SOCK_DGRAM,proto);
 if(fd<0)return -1;
 struct sockaddr_nl a={.nl_family=AF_NETLINK,.nl_groups=groups};
 int size=256*1024;
 setsockopt(fd,SOL_SOCKET,SO_RCVBUF,&size,sizeof size);
 if(bind(fd,(void*)&a,sizeof a)<0){close(fd);return -1;}
 int keep=fcntl(fd,F_DUPFD,6);close(fd);return keep;
}
static int device(char *s,size_t n){
 for(size_t i=0;i<n;){
  size_t len=strnlen(s+i,n-i);
  if(len==n-i)return RESCAN;
  if(!strcmp(s+i,"SUBSYSTEM=usb") || !strcmp(s+i,"SUBSYSTEM=scsi_generic")
     || !strcmp(s+i,"SUBSYSTEM=usb_device"))return USB;
  if(!strcmp(s+i,"INTERFACE=" DEV)) return LINK;
  i+=len+1;
 }
 return 0;
}
static int watch_ip=1;
static int network(void *data,int n,int ix){
 for(struct nlmsghdr *h=data;NLMSG_OK(h,n);h=NLMSG_NEXT(h,n)){
  if(h->nlmsg_type==NLMSG_OVERRUN || h->nlmsg_type==NLMSG_ERROR)return RESCAN;
  if(h->nlmsg_type==RTM_NEWLINK || h->nlmsg_type==RTM_DELLINK){
   if(h->nlmsg_len<NLMSG_LENGTH(sizeof(struct ifinfomsg)))return RESCAN;
   struct ifinfomsg *i=NLMSG_DATA(h);
   if(ix>0 && i->ifi_index==ix)return LINK;
   int rem=IFLA_PAYLOAD(h);
   for(struct rtattr *r=IFLA_RTA(i);RTA_OK(r,rem);r=RTA_NEXT(r,rem))
    if(r->rta_type==IFLA_IFNAME && RTA_PAYLOAD(r)>=sizeof DEV &&
      !memcmp(RTA_DATA(r),DEV,sizeof DEV))return LINK;
  }else if(h->nlmsg_type==RTM_NEWADDR || h->nlmsg_type==RTM_DELADDR){
   if(!watch_ip)continue;
   if(h->nlmsg_len<NLMSG_LENGTH(sizeof(struct ifaddrmsg)))return RESCAN;
   struct ifaddrmsg *a=NLMSG_DATA(h);
   if(a->ifa_family==AF_INET && (!ix || a->ifa_index==(unsigned)ix))return LINK;
  }
 }
 return n ? RESCAN:0;
}
static long long now(void){
 struct timespec ts; clock_gettime(CLOCK_MONOTONIC,&ts);
 return ts.tv_sec*1000LL+ts.tv_nsec/1000000;
}
static int wait_change(int u,int r,int ix,int delay){
 struct pollfd p[2]={{u,POLLIN,0},{r,POLLIN,0}};
 long long end=now()+1000LL*delay;
 for(;;){
  int ms=delay?(int)(end-now()):-1;
  if(delay && ms<=0)return TIME;
  int rc=poll(p,2,ms);
  if(!rc)return TIME;
  if(rc<0){if(errno==EINTR)continue;return FAILED;}
  int event=0;
  for(int j=0;j<2;j++){
   if(p[j].revents&(POLLNVAL|POLLHUP))return FAILED;
   if(!(p[j].revents&(POLLIN|POLLERR)))continue;
   for(int batch=0;batch<64;batch++){
    static unsigned int buf[8192];
    struct sockaddr_nl src={0};socklen_t size=sizeof src;
    int n=recvfrom(p[j].fd,buf,sizeof buf,MSG_DONTWAIT|MSG_TRUNC,(void*)&src,&size);
    if(n<0){
     if(errno==EAGAIN)break;
     if(errno==EINTR)continue;
     return errno==ENOBUFS?RESCAN:FAILED;
    }
    if(src.nl_pid!=0 || size<sizeof src)continue;
    if(n<=0 || (size_t)n>sizeof buf)return RESCAN;
    int e=j?network(buf,n,ix):device((char *)buf,n);
    if(e==RESCAN)return e;
    if(e==USB || !event)event=e;
   }
  }
  if(event)return event;
 }
}
static int ip4(void){
 int fd=socket(AF_INET,SOCK_DGRAM,0);
 struct ifreq i={.ifr_name=DEV};
 if(fd<0)return 2;
 if(ioctl(fd,SIOCGIFADDR,&i)<0)return errno==EADDRNOTAVAIL||errno==ENODEV?1:2;
 struct sockaddr_in a;memcpy(&a,&i.ifr_addr,sizeof a);
 if(!a.sin_addr.s_addr)return 1;
 puts(inet_ntoa(a.sin_addr));return 0;
}
int main(int argc,char **argv){
 if(argc==2 && !strcmp(argv[1],"probe")) return 0;
 if(argc==2 && !strcmp(argv[1],"ipv4"))return ip4();
 // Hand both subscriptions to the shell before it rescans the hardware.
 if(argc>=3 && argc<=50 && (!strcmp(argv[1],"start") || !strcmp(argv[1],"reopen"))){
  int resume=!strcmp(argv[1],"reopen");
  if(resume){
   if(argc<6)return FAILED;
   int old_u=atoi(argv[3]),old_r=atoi(argv[4]);
   if(old_u>=6)close(old_u);
   if(old_r>=6 && old_r!=old_u)close(old_r);
  }
  int u=subscribe(NETLINK_KOBJECT_UEVENT,1);
  int r=subscribe(NETLINK_ROUTE,RTMGRP_LINK|RTMGRP_IPV4_IFADDR);
  if(u<0 || r<0){
   if(u>=0)close(u);
   if(r>=0)close(r);
   u=r=-1;
  }
  char a[16],b[16];snprintf(a,sizeof a,"%d",u);snprintf(b,sizeof b,"%d",r);
  char *args[56]={"sh",argv[2],resume?"--resume":"--events",a,b};
  if(resume)for(int i=5;i<argc;i++)args[i]=argv[i];
  execv(SHELL,args);
  return FAILED;
 }
 if(argc==7 && !strcmp(argv[1],"wait")){
  watch_ip=atoi(argv[6])==1;
  int u=atoi(argv[2]),r=atoi(argv[3]);
  if(u<6||r<6||u==r)return FAILED;
  pid_t parent=getppid();prctl(PR_SET_PDEATHSIG,SIGTERM);
  if(parent==1 || parent!=getppid())return FAILED;
  return wait_change(u,r,atoi(argv[4]),atoi(argv[5]));
 }
 return FAILED;
}
